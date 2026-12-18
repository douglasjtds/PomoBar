import SwiftUI

// Conteúdo do menu. Com o estilo .menu, cada Button vira um item de menu nativo
// e cada Text vira um item desabilitado (só leitura).
struct MenuContent: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Button(playPauseTitle) { viewModel.toggle() }
        Button("Reiniciar") { viewModel.reset() }
        Button("Pular fase") { viewModel.skip() }

        Divider()

        Text("Pomodoros hoje: \(viewModel.completedPomodoros)")

        Divider()

        Button("Sair") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var playPauseTitle: String {
        switch viewModel.status {
        case .idle: return "Iniciar"
        case .running: return "Pausar"
        case .paused: return "Continuar"
        }
    }
}
