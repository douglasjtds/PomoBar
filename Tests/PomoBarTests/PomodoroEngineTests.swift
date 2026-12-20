import Foundation
import Testing
@testable import PomoBar

// Data fixa para os testes: o engine nunca lê o relógio sozinho.
private let t0 = Date(timeIntervalSinceReferenceDate: 0)

@Test func startsIdleInFocusWithFullTime() {
    let engine = PomodoroEngine()
    #expect(engine.phase == .focus)
    #expect(engine.status == .idle)
    #expect(engine.remainingTime(now: t0) == 25 * 60)
    #expect(engine.completedPomodoros == 0)
}

@Test func startCountsDownFromEndDate() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    #expect(engine.status == .running)
    #expect(engine.remainingTime(now: t0 + 60) == 24 * 60)
}

@Test func pauseAndResumePreserveRemainingTime() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    engine.pause(now: t0 + 100)
    #expect(engine.status == .paused)

    // Tempo parado: uma hora depois, o restante continua o mesmo.
    #expect(engine.remainingTime(now: t0 + 3600) == 25 * 60 - 100)

    engine.start(now: t0 + 3600)
    #expect(engine.remainingTime(now: t0 + 3600 + 50) == 25 * 60 - 150)
}

@Test func resetReturnsCurrentPhaseToFullTimeIdle() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    engine.reset()
    #expect(engine.status == .idle)
    #expect(engine.phase == .focus)
    #expect(engine.remainingTime(now: t0 + 500) == 25 * 60)
}

@Test func skipMovesToNextPhaseWithoutCountingPomodoro() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    engine.skip()
    #expect(engine.phase == .shortBreak)
    #expect(engine.status == .idle)
    #expect(engine.remainingTime(now: t0) == 5 * 60)
    #expect(engine.completedPomodoros == 0)
}

@Test func tickBeforeEndReturnsNoEvent() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    #expect(engine.tick(now: t0 + 60) == nil)
    #expect(engine.status == .running)
}

@Test func focusEndGoesToIdleBreakAndCountsPomodoro() {
    var engine = PomodoroEngine()
    engine.start(now: t0)
    let event = engine.tick(now: t0 + 25 * 60)
    #expect(event == .phaseCompleted(.focus))
    #expect(engine.phase == .shortBreak)
    #expect(engine.status == .idle)
    #expect(engine.completedPomodoros == 1)
}

@Test func breakEndGoesToIdleFocus() {
    var engine = PomodoroEngine()
    engine.skip()
    engine.start(now: t0)
    let event = engine.tick(now: t0 + 5 * 60)
    #expect(event == .phaseCompleted(.shortBreak))
    #expect(engine.phase == .focus)
    #expect(engine.status == .idle)
    #expect(engine.completedPomodoros == 0)
}

@Test func lateTickAfterSleepStillCompletesPhase() {
    // Mac dormiu bem depois do fim: o primeiro tick ao acordar fecha a fase.
    var engine = PomodoroEngine()
    engine.start(now: t0)
    #expect(engine.remainingTime(now: t0 + 2 * 3600) == 0)
    #expect(engine.tick(now: t0 + 2 * 3600) == .phaseCompleted(.focus))
}

@Test func countsPomodorosAcrossCycles() {
    var engine = PomodoroEngine()
    var now = t0
    for _ in 0..<3 {
        engine.start(now: now)
        now += 25 * 60
        _ = engine.tick(now: now) // fim do foco
        engine.start(now: now)
        now += 5 * 60
        _ = engine.tick(now: now) // fim da pausa
    }
    #expect(engine.completedPomodoros == 3)
    #expect(engine.phase == .focus)
}

@Test func customDurationsAreUsed() {
    var engine = PomodoroEngine(durations: PhaseDurations(focus: 10, shortBreak: 5))
    #expect(engine.remainingTime(now: t0) == 10)
    engine.start(now: t0)
    #expect(engine.tick(now: t0 + 10) == .phaseCompleted(.focus))
    #expect(engine.remainingTime(now: t0 + 10) == 5)
}
