import Testing
@testable import PomoBar

@Test func focusEndMessage() {
    let message = Notifier.message(for: .focus)
    #expect(message.title == "Foco concluído")
    #expect(message.body == "Hora da pausa de 5 minutos")
}

@Test func breakEndMessage() {
    let message = Notifier.message(for: .shortBreak)
    #expect(message.title == "Pausa concluída")
    #expect(message.body == "Bora voltar ao foco")
}
