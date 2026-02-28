import Foundation

enum TutorialTiming {
    // Shared ticker interval for all time-based updates.
    static let tickInterval: TimeInterval = 0.02

    // Step 1: Wet Clean
    static let wetCleanActivationPressDuration: TimeInterval = 2.0
    static let wetCleanPointDwellDuration: TimeInterval = 1.0

    // Step 3: Lithography
    static let lithographyPressDuration: TimeInterval = 5.0

    // Step 5: Ion Implantation
    static let ionMissLifetime: TimeInterval = 0.35

    // Step 6: Diffusion (normalized progress per second)
    static let diffusionProgressIncreasePerSecond: Double = 0.20
    static let diffusionProgressDecreasePerSecond: Double = 0.15

    // Part 2 Step 5: Final Test (normalized pressure per second)
    static let finalTestPressureIncreasePerSecond: Double = 0.40
    static let finalTestPressureDecreasePerSecond: Double = 0.15
    static let finalTestShakePulseDuration: TimeInterval = 0.28
}
