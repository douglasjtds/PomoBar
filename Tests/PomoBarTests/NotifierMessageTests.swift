import Testing
@testable import PomoBar

@Suite("Notifier.message")
struct NotifierMessageTests {
    private let standard = PhaseDurations.standard

    @Test func focusEndBeforeShortBreak() {
        let message = Notifier.message(finished: .focus, next: .shortBreak, durations: standard)
        #expect(message.title == "Foco concluído")
        #expect(message.body == "Hora da pausa de 5 minutos")
    }

    @Test func focusEndBeforeLongBreak() {
        let message = Notifier.message(finished: .focus, next: .longBreak, durations: standard)
        #expect(message.title == "Foco concluído")
        #expect(message.body == "Hora da pausa longa de 15 minutos")
    }

    @Test func shortBreakEnd() {
        let message = Notifier.message(finished: .shortBreak, next: .focus, durations: standard)
        #expect(message.title == "Pausa concluída")
        #expect(message.body == "Bora voltar ao foco")
    }

    @Test func longBreakEnd() {
        let message = Notifier.message(finished: .longBreak, next: .focus, durations: standard)
        #expect(message.title == "Pausa longa concluída")
        #expect(message.body == "Bora voltar ao foco")
    }

    @Test func describesDurationsInPortuguese() {
        #expect(Notifier.describe(5 * 60) == "5 minutos")
        #expect(Notifier.describe(60) == "1 minuto")
        #expect(Notifier.describe(8) == "8 segundos")
    }
}
