import SwiftUI

// Ponto de entrada do app. O @main diz ao Swift que esta struct é o "Program.Main".
// Não há janela: a única cena é o item na barra de menus.
@main
struct PomoBarApp: App {
    // @StateObject: o SwiftUI cria o view model uma vez e o mantém vivo
    // enquanto o app existir (não recria a cada redesenho).
    @StateObject private var viewModel = TimerViewModel()
    @StateObject private var launchAtLogin = LaunchAtLogin()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(viewModel: viewModel, launchAtLogin: launchAtLogin)
        } label: {
            MenuBarLabel(viewModel: viewModel)
        }
        // .menu usa o menu nativo do macOS, mais leve que um popover (.window).
        .menuBarExtraStyle(.menu)
    }
}
