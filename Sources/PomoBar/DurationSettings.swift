import Foundation

// Preferências de duração escolhidas no menu, salvas em UserDefaults
// (o "appsettings" do macOS: um dicionário chave/valor por app, gravado em disco).
struct DurationSettings {
    static let focusOptions = [25, 50]
    static let shortBreakOptions = [5, 10]

    private static let focusKey = "focusMinutes"
    private static let shortBreakKey = "shortBreakMinutes"

    private let defaults: UserDefaults

    // didSet grava a cada mudança, como um setter de propriedade em C#.
    var focusMinutes: Int {
        didSet { defaults.set(focusMinutes, forKey: Self.focusKey) }
    }
    var shortBreakMinutes: Int {
        didSet { defaults.set(shortBreakMinutes, forKey: Self.shortBreakKey) }
    }

    /// Os testes passam um UserDefaults isolado; o app usa o .standard.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Valor fora das opções (ou ausente: integer(forKey:) devolve 0) volta ao padrão.
        let focus = defaults.integer(forKey: Self.focusKey)
        let shortBreak = defaults.integer(forKey: Self.shortBreakKey)
        focusMinutes = Self.focusOptions.contains(focus) ? focus : Self.focusOptions[0]
        shortBreakMinutes = Self.shortBreakOptions.contains(shortBreak)
            ? shortBreak : Self.shortBreakOptions[0]
    }

    /// A pausa longa não é configurável: vem de fora, fixa.
    func phaseDurations(longBreak: TimeInterval) -> PhaseDurations {
        PhaseDurations(
            focus: TimeInterval(focusMinutes * 60),
            shortBreak: TimeInterval(shortBreakMinutes * 60),
            longBreak: longBreak
        )
    }
}
