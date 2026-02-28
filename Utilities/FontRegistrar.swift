import CoreText
import Foundation

enum FontRegistrar {
    static func registerOrbitronIfNeeded() {
        let bundle = Bundle.main
        let url =
            bundle.url(forResource: "Orbitron-VariableFont_wght", withExtension: "ttf", subdirectory: "Font")
            ?? bundle.url(forResource: "Orbitron-VariableFont_wght", withExtension: "ttf")
            ?? bundle.resourceURL?.appendingPathComponent("Font/Orbitron-VariableFont_wght.ttf")

        guard let fontURL = url else { return }
        CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil)
    }
}
