import SwiftUI

@main
struct MyApp: App {
    @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.systemDefault.rawValue

    init() {
        FontRegistrar.registerOrbitronIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(selectedLanguage: selectedLanguageBinding)
                .environment(\.locale, selectedLanguage.locale)
        }
    }

    private var selectedLanguage: AppLanguage {
        AppLanguage(rawValue: languageCode) ?? .english
    }

    private var selectedLanguageBinding: Binding<AppLanguage> {
        Binding(
            get: { selectedLanguage },
            set: { languageCode = $0.rawValue }
        )
    }
}
