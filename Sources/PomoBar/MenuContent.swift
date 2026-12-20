import SwiftUI

// Conteúdo do menu. Com o estilo .menu, cada Button vira um item de menu nativo
// e cada Text vira um item desabilitado (só leitura). Os títulos literais são
// LocalizedStringKey: o SwiftUI procura a tradução no Localizable.strings do bundle.
struct MenuContent: View {
    @ObservedObject var viewModel: TimerViewModel
    @ObservedObject var launchAtLogin: LaunchAtLogin

    var body: some View {
        Button(playPauseTitle) { viewModel.toggle() }
        Button("Reset") { viewModel.reset() }
        Button("Skip Phase") { viewModel.skip() }

        Divider()

        Text(viewModel.sessionSummaryText)

        Divider()

        // Menu vira submenu; Toggle num menu aparece com a marca ✓ na opção atual.
        Menu("Focus: \(viewModel.focusMinutes) min") {
            ForEach(DurationSettings.focusOptions, id: \.self) { minutes in
                Toggle("\(minutes) min", isOn: Binding(
                    get: { viewModel.focusMinutes == minutes },
                    set: { _ in viewModel.setFocusMinutes(minutes) }
                ))
            }
        }
        Menu("Break: \(viewModel.shortBreakMinutes) min") {
            ForEach(DurationSettings.shortBreakOptions, id: \.self) { minutes in
                Toggle("\(minutes) min", isOn: Binding(
                    get: { viewModel.shortBreakMinutes == minutes },
                    set: { _ in viewModel.setShortBreakMinutes(minutes) }
                ))
            }
        }

        Divider()

        launchAtLoginItem

        Divider()

        Button("Quit") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    // Se o sistema pede aprovação, o item vira um atalho para os Ajustes.
    @ViewBuilder
    private var launchAtLoginItem: some View {
        if launchAtLogin.state == .requiresApproval {
            Button("Open at Login (Approve in Settings…)") { launchAtLogin.toggle() }
        } else {
            Toggle("Open at Login", isOn: Binding(
                get: { launchAtLogin.state == .enabled },
                set: { _ in launchAtLogin.toggle() }
            ))
            .disabled(launchAtLogin.state == .unavailable)
        }
    }

    // LocalizedStringKey (e não String): assim o Button traduz o título.
    private var playPauseTitle: LocalizedStringKey {
        switch viewModel.status {
        case .idle: return "Start"
        case .running: return "Pause"
        case .paused: return "Resume"
        }
    }
}
