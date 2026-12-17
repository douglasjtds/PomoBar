import SwiftUI

// Ponto de entrada do app. O @main diz ao Swift que esta struct é o "Program.Main".
// Não há janela: a única cena é o item na barra de menus.
@main
struct PomoBarApp: App {
    var body: some Scene {
        MenuBarExtra {
            Button("Sair") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            HStack {
                Image(systemName: "timer")
                Text("25:00")
                    .monospacedDigit()
            }
        }
        // .menu usa o menu nativo do macOS, mais leve que um popover (.window).
        .menuBarExtraStyle(.menu)
    }
}
