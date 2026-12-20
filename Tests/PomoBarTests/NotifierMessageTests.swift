import Foundation
import Testing
@testable import PomoBar

@Suite("Notifier.message")
struct NotifierMessageTests {
    private let standard = PhaseDurations.standard
    private let pt = Localization.portuguese
    private let en = Localization.english

    private func message(_ finished: Phase, _ next: Phase,
                         _ l10n: (bundle: Bundle, locale: Locale)) -> (title: String, body: String) {
        Notifier.message(finished: finished, next: next, durations: standard,
                         bundle: l10n.bundle, locale: l10n.locale)
    }

    @Test func focusEndBeforeShortBreak() {
        #expect(message(.focus, .shortBreak, pt) == ("Foco concluído", "Hora da pausa de 5 minutos"))
        #expect(message(.focus, .shortBreak, en) == ("Focus complete", "Time for a break: 5 minutes"))
    }

    @Test func focusEndBeforeLongBreak() {
        #expect(message(.focus, .longBreak, pt) == ("Foco concluído", "Hora da pausa longa de 15 minutos"))
        #expect(message(.focus, .longBreak, en) == ("Focus complete", "Time for a long break: 15 minutes"))
    }

    @Test func shortBreakEnd() {
        #expect(message(.shortBreak, .focus, pt) == ("Pausa concluída", "Bora voltar ao foco"))
        #expect(message(.shortBreak, .focus, en) == ("Break complete", "Back to focus"))
    }

    @Test func longBreakEnd() {
        #expect(message(.longBreak, .focus, pt) == ("Pausa longa concluída", "Bora voltar ao foco"))
        #expect(message(.longBreak, .focus, en) == ("Long break complete", "Back to focus"))
    }

    @Test func describesDurationsWithPlurals() {
        #expect(Notifier.describe(5 * 60, bundle: pt.bundle, locale: pt.locale) == "5 minutos")
        #expect(Notifier.describe(60, bundle: pt.bundle, locale: pt.locale) == "1 minuto")
        #expect(Notifier.describe(8, bundle: pt.bundle, locale: pt.locale) == "8 segundos")
        #expect(Notifier.describe(5 * 60, bundle: en.bundle, locale: en.locale) == "5 minutes")
        #expect(Notifier.describe(60, bundle: en.bundle, locale: en.locale) == "1 minute")
        #expect(Notifier.describe(1, bundle: en.bundle, locale: en.locale) == "1 second")
    }
}
