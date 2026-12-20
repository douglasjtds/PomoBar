import Foundation
import Testing
@testable import PomoBar

private let t0 = Date(timeIntervalSinceReferenceDate: 0)
private let longer = PhaseDurations(focus: 50 * 60, shortBreak: 10 * 60)

@Suite("Troca de durações")
struct DurationChangeTests {
    @Test func changeWhileIdleAppliesImmediately() {
        var engine = PomodoroEngine()
        engine.updateDurations(longer)
        #expect(engine.remainingTime(now: t0) == 50 * 60)
    }

    @Test func changeWhileRunningKeepsCurrentPhaseAndAppliesToNext() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        engine.updateDurations(longer)
        #expect(engine.remainingTime(now: t0 + 60) == 24 * 60)
        #expect(engine.tick(now: t0 + 25 * 60) == .phaseCompleted(.focus))
        #expect(engine.remainingTime(now: t0 + 25 * 60) == 10 * 60) // pausa nova
    }

    @Test func changeWhilePausedKeepsRemainingTime() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        engine.pause(now: t0 + 100)
        engine.updateDurations(longer)
        #expect(engine.remainingTime(now: t0 + 200) == 25 * 60 - 100)
    }

    @Test func resetAfterChangeUsesNewDuration() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        engine.updateDurations(longer)
        engine.reset()
        #expect(engine.remainingTime(now: t0) == 50 * 60)
    }

    @Test func focusTimeCountsLengthInEffectWhenFocusStarted() {
        var engine = PomodoroEngine()
        engine.start(now: t0)
        engine.updateDurations(longer) // no meio de um foco de 25 min
        _ = engine.tick(now: t0 + 25 * 60)
        #expect(engine.completedFocusTime == 25 * 60)
    }
}

@Suite("DurationSettings")
struct DurationSettingsTests {
    /// UserDefaults isolado, apagado a cada teste: não toca nas preferências reais.
    private func makeDefaults() -> UserDefaults {
        let name = "PomoBarTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func defaultsToStandardDurations() {
        let settings = DurationSettings(defaults: makeDefaults())
        #expect(settings.focusMinutes == 25)
        #expect(settings.shortBreakMinutes == 5)
    }

    @Test func savesAndLoadsChoices() {
        let defaults = makeDefaults()
        var settings = DurationSettings(defaults: defaults)
        settings.focusMinutes = 50
        settings.shortBreakMinutes = 10
        let reloaded = DurationSettings(defaults: defaults)
        #expect(reloaded.focusMinutes == 50)
        #expect(reloaded.shortBreakMinutes == 10)
    }

    @Test func ignoresValuesOutsideTheOptions() {
        let defaults = makeDefaults()
        defaults.set(37, forKey: "focusMinutes")
        defaults.set(-1, forKey: "shortBreakMinutes")
        let settings = DurationSettings(defaults: defaults)
        #expect(settings.focusMinutes == 25)
        #expect(settings.shortBreakMinutes == 5)
    }

    @Test func buildsPhaseDurationsKeepingLongBreak() {
        var settings = DurationSettings(defaults: makeDefaults())
        settings.focusMinutes = 50
        let durations = settings.phaseDurations(longBreak: 15 * 60)
        #expect(durations == PhaseDurations(focus: 50 * 60, shortBreak: 5 * 60, longBreak: 15 * 60))
    }
}
