import Foundation

// Nos testes não existe .app, então Bundle.main não tem as traduções.
// Este helper abre a pasta .lproj do repositório como um Bundle, para os
// testes conferirem os textos em cada idioma.
enum Localization {
    static let english = load("en", locale: "en_US")
    static let portuguese = load("pt-BR", locale: "pt_BR")

    private static func load(_ language: String, locale: String) -> (bundle: Bundle, locale: Locale) {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // PomoBarTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent()
        let path = repoRoot.appendingPathComponent("Resources/\(language).lproj").path
        guard let bundle = Bundle(path: path) else { fatalError("Missing \(path)") }
        return (bundle, Locale(identifier: locale))
    }
}
