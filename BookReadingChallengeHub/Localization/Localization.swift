import Foundation
import Observation

/// Runtime localization driven by `settings.language` (not the device locale),
/// mirroring the i18next setup in src/i18n. English keys are the source strings;
/// translations.json maps each key to [uk, ru].
@MainActor
@Observable
final class Localization {
    var language: AppLanguage = .en
    private let table: [String: [String]]

    init() {
        if let url = Bundle.main.url(forResource: "translations", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let parsed = try? JSONDecoder().decode([String: [String]].self, from: data) {
            table = parsed
        } else {
            table = [:]
        }
    }

    /// Translate a key. Falls back to the English key when missing.
    func t(_ key: String) -> String { t(key, language: language) }

    /// Translate a key into an explicit language (used off the view layer, e.g.
    /// when building notification text for the stored language).
    func t(_ key: String, language: AppLanguage) -> String {
        guard !key.isEmpty else { return "" }
        switch language {
        case .en:
            return key
        case .uk:
            return table[key]?.first ?? key
        case .ru:
            let pair = table[key]
            return (pair?.count ?? 0) > 1 ? pair![1] : (pair?.first ?? key)
        }
    }
}
