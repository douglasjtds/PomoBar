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

    nonisolated static func message(
        finished: Phase, next: Phase, durations: PhaseDurations
    ) -> (title: String, body: String) {
        switch finished {
        case .focus:
            // O texto vem da duração real, não de um "5 minutos" fixo.
            let breakName = next == .longBreak ? "pausa longa" : "pausa"
            let length = describe(durations.duration(of: next))
            return ("Foco concluído", "Hora da \(breakName) de \(length)")
        case .shortBreak:
            return ("Pausa concluída", "Bora voltar ao foco")
        case .longBreak:
            return ("Pausa longa concluída", "Bora voltar ao foco")
        }
    }

    /// "5 minutos", "1 minuto" ou, no modo debug curto, "8 segundos".
    nonisolated static func describe(_ duration: TimeInterval) -> String {
        let seconds = Int(duration.rounded())
        guard seconds >= 60 else { return "\(seconds) segundos" }
        let minutes = seconds / 60
        return minutes == 1 ? "1 minuto" : "\(minutes) minutos"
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
