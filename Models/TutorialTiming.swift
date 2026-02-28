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
    static let autoAdvanceDelay: TimeInterval = 0.55

    // Part 2 Step 4: Molding text typewriter timings
    static let moldingTitleDelay: TimeInterval = 0.35
    static let moldingTitleCharInterval: TimeInterval = 0.13
    static let moldingEditionDelay: TimeInterval = 2.7
    static let moldingEditionCharInterval: TimeInterval = 0.22
    static let moldingNameDelay: TimeInterval = 3.5
    static let moldingNameCharInterval: TimeInterval = 0.16
    static let moldingDateDelay: TimeInterval = 5.5
    static let moldingDateCharInterval: TimeInterval = 0.14
}
