import Foundation

// Lógica pura do Pomodoro: nada de SwiftUI/AppKit aqui.
// Toda operação recebe `now` em vez de chamar Date(), para ser testável.

enum Phase: Equatable {
    case focus
    case shortBreak

    var next: Phase {
        switch self {
        case .focus: return .shortBreak
        case .shortBreak: return .focus
        }
    }
}

enum TimerStatus: Equatable {
    case idle
    case running
    case paused
}

enum EngineEvent: Equatable {
    case phaseCompleted(Phase)
}

struct PhaseDurations: Equatable {
    var focus: TimeInterval
    var shortBreak: TimeInterval

    static let standard = PhaseDurations(focus: 25 * 60, shortBreak: 5 * 60)

    func duration(of phase: Phase) -> TimeInterval {
        switch phase {
        case .focus: return focus
        case .shortBreak: return shortBreak
        }
    }
}

struct PomodoroEngine {
    let durations: PhaseDurations

    private(set) var phase: Phase = .focus
    private(set) var status: TimerStatus = .idle
    private(set) var completedPomodoros = 0

    // Só existe enquanto roda: o restante é sempre endDate - now (sem drift).
    private var endDate: Date?
    // Só existe enquanto pausado: o restante fica congelado.
    private var pausedRemaining: TimeInterval?

    init(durations: PhaseDurations = .standard) {
        self.durations = durations
    }

    func remainingTime(now: Date) -> TimeInterval {
        switch status {
        case .running:
            return max(0, (endDate ?? now).timeIntervalSince(now))
        case .paused:
            return pausedRemaining ?? durations.duration(of: phase)
        case .idle:
            return durations.duration(of: phase)
        }
    }

    /// Inicia do zero (idle) ou retoma de onde parou (paused).
    mutating func start(now: Date) {
        guard status != .running else { return }
        let remaining = remainingTime(now: now)
        endDate = now.addingTimeInterval(remaining)
        pausedRemaining = nil
        status = .running
    }

    mutating func pause(now: Date) {
        guard status == .running else { return }
        pausedRemaining = remainingTime(now: now)
        endDate = nil
        status = .paused
    }

    /// Volta a fase atual ao tempo cheio, parada.
    mutating func reset() {
        endDate = nil
        pausedRemaining = nil
        status = .idle
    }

    /// Vai para a próxima fase sem contar pomodoro.
    mutating func skip() {
        phase = phase.next
        reset()
    }

    /// Chamado pelo timer da UI. Se a fase acabou, avança e devolve o evento.
    mutating func tick(now: Date) -> EngineEvent? {
        guard status == .running, remainingTime(now: now) <= 0 else { return nil }
        let finished = phase
        if finished == .focus {
            completedPomodoros += 1
        }
        skip()
        return .phaseCompleted(finished)
    }
}
