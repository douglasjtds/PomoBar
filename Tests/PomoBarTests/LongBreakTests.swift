import Foundation
import Testing
@testable import PomoBar

private let t0 = Date(timeIntervalSinceReferenceDate: 0)

/// Roda a fase atual até o fim e devolve o novo "agora".
private func finishPhase(_ engine: inout PomodoroEngine, at now: Date) -> Date {
    engine.start(now: now)
    let end = now + engine.remainingTime(now: now)
    _ = engine.tick(now: end)
    return end
}

@Suite("Pausa longa")
struct LongBreakTests {
    @Test func fourthCompletedFocusGoesToLongBreak() {
        var engine = PomodoroEngine()
        var now = t0
        for _ in 0..<3 {
            now = finishPhase(&engine, at: now) // foco
            #expect(engine.phase == .shortBreak)
            now = finishPhase(&engine, at: now) // pausa curta
        }
        now = finishPhase(&engine, at: now) // 4º foco
        #expect(engine.completedPomodoros == 4)
        #expect(engine.phase == .longBreak)
        #expect(engine.status == .idle)
        #expect(engine.remainingTime(now: now) == 15 * 60)
    }

    @Test func eighthCompletedFocusAlsoGoesToLongBreak() {
        var engine = PomodoroEngine()
        var now = t0
        for _ in 0..<7 {
            now = finishPhase(&engine, at: now) // foco
            now = finishPhase(&engine, at: now) // pausa (curta ou longa)
        }
        now = finishPhase(&engine, at: now) // 8º foco
        #expect(engine.completedPomodoros == 8)
        #expect(engine.phase == .longBreak)
    }

    @Test func longBreakEndReturnsToFocus() {
        var engine = PomodoroEngine()
        var now = t0
        for _ in 0..<4 {
            now = finishPhase(&engine, at: now)
            if engine.phase == .shortBreak { now = finishPhase(&engine, at: now) }
        }
        #expect(engine.phase == .longBreak)
        engine.start(now: now)
        #expect(engine.tick(now: now + 15 * 60) == .phaseCompleted(.longBreak))
        #expect(engine.phase == .focus)
        #expect(engine.status == .idle)
    }

    @Test func skippedFocusGoesToShortBreakEvenAtMultipleOfFour() {
        var engine = PomodoroEngine()
        var now = t0
        for _ in 0..<4 {
            now = finishPhase(&engine, at: now) // foco
            now = finishPhase(&engine, at: now) // pausa
        }
        #expect(engine.completedPomodoros == 4)
        #expect(engine.phase == .focus)
        engine.skip() // pular não conclui pomodoro: nada de pausa longa
        #expect(engine.phase == .shortBreak)
        #expect(engine.completedPomodoros == 4)
    }

    @Test func skippingABreakGoesToFocus() {
        var engine = PomodoroEngine()
        engine.skip()
        #expect(engine.phase == .shortBreak)
        engine.skip()
        #expect(engine.phase == .focus)
    }
}
