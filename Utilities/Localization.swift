import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"

    static let storageKey = "app.language"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .traditionalChinese: return "繁體中文"
        case .japanese: return "日本語"
        }
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    static var systemDefault: AppLanguage {
        guard let preferred = Locale.preferredLanguages.first else { return .english }
        return language(for: preferred)
    }

    static func language(for localeIdentifier: String) -> AppLanguage {
        let identifier = localeIdentifier.replacingOccurrences(of: "_", with: "-").lowercased()

        if identifier.hasPrefix("ja") {
            return .japanese
        }

        if identifier.hasPrefix("zh"),
           identifier.contains("hant")
            || identifier.contains("-tw")
            || identifier.contains("-hk")
            || identifier.contains("-mo") {
            return .traditionalChinese
        }

        return .english
    }
}

enum L10n {
    static func string(_ key: String, locale: Locale) -> String {
        let language = AppLanguage.language(for: locale.identifier)
        let localizedBundle = Bundle.main.path(forResource: language.rawValue, ofType: "lproj")
            .flatMap(Bundle.init(path:))
            ?? .main

        return String(
            localized: String.LocalizationValue(key),
            bundle: localizedBundle,
            locale: locale
        )
    }
}
