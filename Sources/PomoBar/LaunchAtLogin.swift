import AppKit
import ServiceManagement
import os

private let logger = Logger(subsystem: "com.douglasjtds.pomobar", category: "LaunchAtLogin")

// Camada fina sobre o SMAppService (macOS 13+), a API oficial para "itens de início".
// O estado mora no sistema (Ajustes > Geral > Itens de Início), não no UserDefaults:
// o usuário pode mudar por lá, então o status é sempre lido de novo do sistema.
@MainActor
final class LaunchAtLogin: ObservableObject {
    enum State: Equatable {
        case unavailable       // sem bundle (swift run): o item fica desabilitado
        case disabled
        case enabled
        case requiresApproval  // registrado, mas o usuário precisa liberar nos Ajustes
    }

    @Published private(set) var state: State = .unavailable

    private let hasBundle = Bundle.main.bundleIdentifier != nil

    init() {
        refresh()
        // Relê o status a cada abertura do menu (o app só tem esse menu), para
        // refletir mudanças feitas nos Ajustes. Uma consulta por abertura, não por segundo.
        NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        // Sem bundle, nem consulta o sistema: o SMAppService precisa de um .app.
        guard hasBundle else { state = .unavailable; return }
        let newState = Self.state(for: SMAppService.mainApp.status, hasBundle: true)
        if newState != state { state = newState }  // evita redesenho à toa
    }

    func toggle() {
        switch state {
        case .unavailable:
            return
        case .requiresApproval:
            SMAppService.openSystemSettingsLoginItems()
        case .disabled:
            perform("register") { try SMAppService.mainApp.register() }
        case .enabled:
            perform("unregister") { try SMAppService.mainApp.unregister() }
        }
        refresh()
    }

    // Converte o status do sistema no estado do menu. Puro, para dar para testar.
    nonisolated static func state(for status: SMAppService.Status, hasBundle: Bool) -> State {
        guard hasBundle else { return .unavailable }
        switch status {
        case .enabled: return .enabled
        case .requiresApproval: return .requiresApproval
        case .notRegistered, .notFound: return .disabled
        @unknown default: return .disabled
        }
    }

    private func perform(_ action: String, _ body: () throws -> Void) {
        do {
            try body()
            logger.info("Launch at login \(action, privacy: .public) ok")
        } catch {
            logger.error("Launch at login \(action, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
