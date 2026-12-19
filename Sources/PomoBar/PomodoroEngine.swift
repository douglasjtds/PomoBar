import Foundation

// Lógica pura do Pomodoro: nada de SwiftUI/AppKit aqui.
// Toda operação recebe `now` em vez de chamar Date(), para ser testável.

enum Phase: Equatable {
    case focus
    case shortBreak
    case longBreak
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
    // Valor padrão: quem não passa a pausa longa no init fica com 15 min.
    var longBreak: TimeInterval = 15 * 60

    static let standard = PhaseDurations(focus: 25 * 60, shortBreak: 5 * 60)

    func duration(of phase: Phase) -> TimeInterval {
        switch phase {
        case .focus: return focus
        case .shortBreak: return shortBreak
        case .longBreak: return longBreak
        }
    }
}

struct PomodoroEngine {
    /// A cada quantos pomodoros concluídos vem a pausa longa.
    static let longBreakInterval = 4

    private(set) var durations: PhaseDurations

    private(set) var phase: Phase = .focus
    private(set) var status: TimerStatus = .idle
    private(set) var completedPomodoros = 0
    /// Soma da duração dos focos concluídos nesta sessão (pular e resetar não contam).
    private(set) var completedFocusTime: TimeInterval = 0

    // Só existe enquanto roda: o restante é sempre endDate - now (sem drift).
    private var endDate: Date?
    // Só existe enquanto pausado: o restante fica congelado.
    private var pausedRemaining: TimeInterval?
    // Duração que valia quando a fase começou. Se as durações mudarem no meio,
    // o resumo da sessão ainda soma o tamanho real do foco.
    private var startedPhaseLength: TimeInterval?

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
        if status == .idle {
            startedPhaseLength = durations.duration(of: phase)
        }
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
        startedPhaseLength = nil
        status = .idle
    }

    /// Troca as durações. Parado (idle), vale na hora; rodando ou pausado, o
    /// tempo atual não muda (endDate e pausedRemaining já estão fixados) e o
    /// valor novo entra a partir da próxima fase.
    mutating func updateDurations(_ newDurations: PhaseDurations) {
        durations = newDurations
    }

    /// Vai para a próxima fase sem contar pomodoro.
    mutating func skip() {
        advance(focusCompleted: false)
    }

    /// Chamado pelo timer da UI. Se a fase acabou, avança e devolve o evento.
    mutating func tick(now: Date) -> EngineEvent? {
        guard status == .running, remainingTime(now: now) <= 0 else { return nil }
        let finished = phase
        if finished == .focus {
            completedPomodoros += 1
            completedFocusTime += startedPhaseLength ?? durations.focus
        }
        advance(focusCompleted: finished == .focus)
        return .phaseCompleted(finished)
    }

    /// Escolhe a próxima fase e a deixa parada (idle). Só um foco concluído
    /// pode levar à pausa longa: pular o foco nunca conta.
    private mutating func advance(focusCompleted: Bool) {
        switch phase {
        case .focus:
            let isLongBreakDue = focusCompleted
                && completedPomodoros % Self.longBreakInterval == 0
            phase = isLongBreakDue ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            phase = .focus
        }
        reset()
    }
}
