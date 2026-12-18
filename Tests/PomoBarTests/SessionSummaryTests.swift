import Foundation
import Testing
@testable import PomoBar

private let t0 = Date(timeIntervalSinceReferenceDate: 0)

@Suite("Resumo da sessão")
struct SessionSummaryTests {
    @Test func startsWithNoFocusTime() {
        #expect(PomodoroEngine().completedFocusTime == 0)
    }

    @Test func addsFullFocusLengthOnlyWhenFocusCompletes() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        _ = engine.tick(now: t0 + 25 * 60) // fim do foco
        #expect(engine.completedFocusTime == 25 * 60)

        engine.start(now: t0 + 25 * 60)
        _ = engine.tick(now: t0 + 30 * 60) // fim da pausa: não soma
        #expect(engine.completedFocusTime == 25 * 60)
    }

    @Test func skipAndResetDoNotAddFocusTime() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        engine.reset()
        engine.start(now: t0)
        _ = engine.tick(now: t0 + 20 * 60)
        engine.skip()
        #expect(engine.completedFocusTime == 0)
    }

    @Test func usesCustomFocusLength() {
        var engine = PomodoroEngine(durations: PhaseDurations(focus: 10, shortBreak: 5))
        engine.start(now: t0)
        _ = engine.tick(now: t0 + 10)
        #expect(engine.completedFocusTime == 10)
    }

    @Test func formatsFocusTime() {
        #expect(TimerViewModel.formatFocusTime(0) == "0 min")
        #expect(TimerViewModel.formatFocusTime(20) == "20 s")
        #expect(TimerViewModel.formatFocusTime(45 * 60) == "45 min")
        #expect(TimerViewModel.formatFocusTime(60 * 60) == "1h")
        #expect(TimerViewModel.formatFocusTime(75 * 60) == "1h 15min")
    }

    @Test func buildsSummaryLine() {
        #expect(TimerViewModel.sessionSummary(pomodoros: 0, focusTime: 0)
            == "Nesta sessão: 0 pomodoros · 0 min de foco")
        #expect(TimerViewModel.sessionSummary(pomodoros: 1, focusTime: 25 * 60)
            == "Nesta sessão: 1 pomodoro · 25 min de foco")
        #expect(TimerViewModel.sessionSummary(pomodoros: 3, focusTime: 75 * 60)
            == "Nesta sessão: 3 pomodoros · 1h 15min de foco")
    }
}
