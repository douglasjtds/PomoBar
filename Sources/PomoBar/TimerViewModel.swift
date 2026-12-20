import Foundation
import Combine

// Ponte entre o engine (lógica pura) e a UI. Dono do único Timer do app.
// @MainActor: tudo aqui roda na thread principal, como a UI.
@MainActor
final class TimerViewModel: ObservableObject {
    @Published private(set) var phase: Phase
    @Published private(set) var status: TimerStatus
    @Published private(set) var remainingText: String
    @Published private(set) var sessionSummaryText: String
    @Published private(set) var focusMinutes: Int
    @Published private(set) var shortBreakMinutes: Int

    private var engine: PomodoroEngine
    private var settings = DurationSettings()
    private let notifier = Notifier()
    // Só existe enquanto o status é running. Pausado ou parado: nil, CPU zero.
    private var timer: Timer?

    init() {
        let engine = PomodoroEngine(durations: Self.makeDurations(settings))
        self.engine = engine
        focusMinutes = settings.focusMinutes
        shortBreakMinutes = settings.shortBreakMinutes
        phase = engine.phase
        status = engine.status
        remainingText = Self.format(engine.remainingTime(now: Date()))
        sessionSummaryText = Self.sessionSummary(pomodoros: 0, focusTime: 0)
    }

    func toggle() {
        let now = Date()
        if engine.status == .running {
            engine.pause(now: now)
        } else {
            notifier.requestPermissionIfNeeded()
            engine.start(now: now)
        }
        refresh(now: now)
    }

    func reset() {
        engine.reset()
        refresh(now: Date())
    }

    func skip() {
        engine.skip()
        refresh(now: Date())
    }

    func setFocusMinutes(_ minutes: Int) {
        settings.focusMinutes = minutes
        applySettings()
    }

    func setShortBreakMinutes(_ minutes: Int) {
        settings.shortBreakMinutes = minutes
        applySettings()
    }

    // Parado, a barra já mostra a duração nova; rodando, vale a partir da próxima fase.
    // A pausa longa não muda (15 min, ou 8 s no modo debug curto).
    private func applySettings() {
        focusMinutes = settings.focusMinutes
        shortBreakMinutes = settings.shortBreakMinutes
        engine.updateDurations(settings.phaseDurations(longBreak: engine.durations.longBreak))
        refresh(now: Date())
    }

    private func tick() {
        let now = Date()
        if case .phaseCompleted(let finished) = engine.tick(now: now) {
            // Depois do tick, engine.phase já é a próxima fase.
            notifier.phaseCompleted(finished, next: engine.phase, durations: engine.durations)
        }
        refresh(now: now)
    }

    // Copia o estado do engine para as propriedades publicadas e liga/desliga o timer.
    private func refresh(now: Date) {
        phase = engine.phase
        status = engine.status
        remainingText = Self.format(engine.remainingTime(now: now))
        sessionSummaryText = Self.sessionSummary(
            pomodoros: engine.completedPomodoros,
            focusTime: engine.completedFocusTime
        )
        updateTimer()
    }

    private func updateTimer() {
        if engine.status == .running {
            guard timer == nil else { return }
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                // O Timer dispara na main run loop; isto só avisa o compilador.
                MainActor.assumeIsolated { self?.tick() }
            }
            // Folga para o macOS agrupar wakeups com outros eventos e economizar energia.
            timer.tolerance = 0.2
            // .common: continua disparando com o menu aberto (modo de tracking).
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    /// Formata segundos restantes como mm:ss. Arredonda para cima: 1499,4 s vira 25:00
    /// só no instante do play, e a tela nunca mostra 00:00 antes da hora.
    nonisolated static func format(_ remaining: TimeInterval) -> String {
        let total = Int(max(0, remaining).rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// "This session: 3 pomodoros · 1h 15min focused" (ou a tradução do sistema).
    /// O plural (1 pomodoro / 3 pomodoros) fica no Localizable.stringsdict.
    nonisolated static func sessionSummary(
        pomodoros: Int, focusTime: TimeInterval, bundle: Bundle = .main, locale: Locale = .current
    ) -> String {
        let time = formatFocusTime(focusTime)
        return String(localized: "This session: \(pomodoros) pomodoros · \(time) focused",
                      bundle: bundle, locale: locale)
    }

    /// "45 min", "1h", "1h 15min". Abaixo de 1 minuto (só no modo debug curto) mostra segundos.
    nonisolated static func formatFocusTime(_ time: TimeInterval) -> String {
        let seconds = Int(time.rounded())
        if seconds > 0 && seconds < 60 { return "\(seconds) s" }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)min"
    }

    /// Durações salvas no menu. Com POMOBAR_DEBUG_SHORT=1, começa com foco de 10 s,
    /// pausa de 5 s e pausa longa de 8 s; escolher uma duração no menu aplica os
    /// minutos de verdade. O #if DEBUG tira esse código do build de release.
    private static func makeDurations(_ settings: DurationSettings) -> PhaseDurations {
        #if DEBUG
        if ProcessInfo.processInfo.environment["POMOBAR_DEBUG_SHORT"] == "1" {
            return PhaseDurations(focus: 10, shortBreak: 5, longBreak: 8)
        }
        #endif
        return settings.phaseDurations(longBreak: PhaseDurations.standard.longBreak)
    }
}
