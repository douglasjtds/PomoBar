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

    func phaseCompleted(_ finished: Phase, next: Phase, durations: PhaseDurations) {
        // O som toca sempre, mesmo sem permissão ou sem bundle.
        NSSound(named: "Glass")?.play()

        guard let center else { return }
        let message = Self.message(finished: finished, next: next, durations: durations)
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

    // Os textos saem dos Localizable.strings do bundle, no idioma do sistema.
    // A chave é o texto em inglês; bundle e locale são parâmetros só para os testes.
    nonisolated static func message(
        finished: Phase, next: Phase, durations: PhaseDurations,
        bundle: Bundle = .main, locale: Locale = .current
    ) -> (title: String, body: String) {
        let backToFocus = String(localized: "Back to focus", bundle: bundle, locale: locale)
        switch finished {
        case .focus:
            // O texto vem da duração real, não de um "5 minutos" fixo.
            let length = describe(durations.duration(of: next), bundle: bundle, locale: locale)
            let body = next == .longBreak
                ? String(localized: "Time for a long break: \(length)", bundle: bundle, locale: locale)
                : String(localized: "Time for a break: \(length)", bundle: bundle, locale: locale)
            return (String(localized: "Focus complete", bundle: bundle, locale: locale), body)
        case .shortBreak:
            return (String(localized: "Break complete", bundle: bundle, locale: locale), backToFocus)
        case .longBreak:
            return (String(localized: "Long break complete", bundle: bundle, locale: locale), backToFocus)
        }
    }

    /// "5 minutes", "1 minute" ou, no modo debug curto, "8 seconds" (plural via .stringsdict).
    nonisolated static func describe(
        _ duration: TimeInterval, bundle: Bundle = .main, locale: Locale = .current
    ) -> String {
        let seconds = Int(duration.rounded())
        guard seconds >= 60 else {
            return String(localized: "\(seconds) seconds", bundle: bundle, locale: locale)
        }
        return String(localized: "\(seconds / 60) minutes", bundle: bundle, locale: locale)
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
