import SwiftUI

// O que aparece na barra de menus: ícone da fase + tempo restante.
struct MenuBarLabel: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        HStack {
            Image(systemName: iconName)
            // monospacedDigit: todos os dígitos com a mesma largura, o texto não "pula".
            Text(viewModel.remainingText)
                .monospacedDigit()
        }
    }

    private var iconName: String {
        switch viewModel.phase {
        case .focus: return "brain.head.profile"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "figure.walk"
        }
    }
}
