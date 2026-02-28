import SwiftUI

@main
struct MyApp: App {
    init() {
        FontRegistrar.registerOrbitronIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
