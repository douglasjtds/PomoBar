import AppKit
import UserNotifications
import os

// Log do sistema: aparece no Console.app e no `log stream`, filtrando pelo subsystem.
private let logger = Logger(subsystem: "com.douglasjtds.pomobar", category: "Notifier")

// Avisa o fim de cada fase com notificação nativa + som curto do sistema.
// NSObject porque o delegate do UserNotifications é um protocolo Objective-C.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private var didRequestPermission = false

    // Sem bundle (rodando o binário solto ou via `swift run`) não há bundle identifier,
    // e só chamar UNUserNotificationCenter.current() já derruba o app. Nesse caso: nil.
    private lazy var center: UNUserNotificationCenter? = {
        guard Bundle.main.bundleIdentifier != nil else {
            logger.notice("Sem bundle identifier: notificações desligadas, só o som vai tocar.")
            return nil
        }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        return center
    }()

    /// Pede permissão uma única vez, no primeiro play (não ao abrir o app).
    func requestPermissionIfNeeded() {
        guard !didRequestPermission else { return }
        didRequestPermission = true
        center?.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error {
                logger.error("Falha ao pedir permissão: \(error.localizedDescription, privacy: .public)")
            } else {
                logger.notice("Permissão de notificação: \(granted ? "concedida" : "negada", privacy: .public)")
            }
        }
    }

    func phaseCompleted(_ phase: Phase) {
        // O som toca sempre, mesmo sem permissão ou sem bundle.
        NSSound(named: "Glass")?.play()

        guard let center else { return }
        let message = Self.message(for: phase)
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        // Sem som na notificação: o NSSound acima já toca, evita som duplicado.

        // trigger nil = entrega imediata.
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        center.add(request) { error in
            if let error {
                logger.error("Falha ao enviar notificação: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    nonisolated static func message(for phase: Phase) -> (title: String, body: String) {
        switch phase {
        case .focus: return ("Foco concluído", "Hora da pausa de 5 minutos")
        case .shortBreak: return ("Pausa concluída", "Bora voltar ao foco")
        }
    }

    // Por padrão o macOS não mostra o banner se o app está ativo (ex.: menu aberto).
    // Este delegate pede para mostrar mesmo assim.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner])
    }
}
