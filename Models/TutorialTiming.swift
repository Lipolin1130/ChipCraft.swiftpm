import Foundation

enum TutorialTiming {
    // Shared ticker interval for all time-based updates.
    static let tickInterval: TimeInterval = 0.02

    // Step 1: Wet Clean
    static let wetCleanActivationPressDuration: TimeInterval = 2.0
    static let wetCleanPointDwellDuration: TimeInterval = 1.0

    // Step 3: Lithography
    static let lithographyPressDuration: TimeInterval = 3.0

    // Step 5: Ion Implantation
    static let ionMissLifetime: TimeInterval = 0.35

    // Step 6: Diffusion (normalized progress per second)
    static let diffusionTargetRangeCelsius: ClosedRange<Int> = 900...1200
    static let diffusionProgressIncreasePerSecond: Double = 0.20
    static let diffusionProgressDecreasePerSecond: Double = 0.15

    // Part 2 Step 6: Final Test
    static let finalTestPerPointHoldDuration: TimeInterval = 3.0
    static let autoAdvanceDelay: TimeInterval = 0.55
    static let finalTestAutoAdvanceDelay: TimeInterval = 1.6

    // Part 2 Step 4: Molding text typewriter timings
    static let moldingTitleDelay: TimeInterval = 0.35
    static let moldingTitleCharInterval: TimeInterval = 0.13
    static let moldingEditionDelay: TimeInterval = 3.5
    static let moldingEditionCharInterval: TimeInterval = 0.22
    static let moldingNameDelay: TimeInterval = 4.1
    static let moldingNameCharInterval: TimeInterval = 0.16
    static let moldingDateDelay: TimeInterval = 6.0
    static let moldingDateCharInterval: TimeInterval = 0.14
}
