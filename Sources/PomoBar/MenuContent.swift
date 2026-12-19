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

        Text(viewModel.sessionSummaryText)

        Divider()

        // Menu vira submenu; Toggle num menu aparece com a marca ✓ na opção atual.
        Menu("Foco: \(viewModel.focusMinutes) min") {
            ForEach(DurationSettings.focusOptions, id: \.self) { minutes in
                Toggle("\(minutes) min", isOn: Binding(
                    get: { viewModel.focusMinutes == minutes },
                    set: { _ in viewModel.setFocusMinutes(minutes) }
                ))
            }
        }
        Menu("Pausa: \(viewModel.shortBreakMinutes) min") {
            ForEach(DurationSettings.shortBreakOptions, id: \.self) { minutes in
                Toggle("\(minutes) min", isOn: Binding(
                    get: { viewModel.shortBreakMinutes == minutes },
                    set: { _ in viewModel.setShortBreakMinutes(minutes) }
                ))
            }
        }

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
