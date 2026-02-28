import CoreGraphics
import Foundation
import SwiftUI

struct CircuitTrace: Identifiable {
    let id = UUID()
    let points: [CGPoint]
}

struct IonTarget: Identifiable {
    let id = UUID()
    let point: CGPoint
    var hit: Bool
}

struct IonMissTap: Identifiable {
    let id = UUID()
    let point: CGPoint
    let time: Date
}

struct IonHit: Identifiable {
    let id = UUID()
    let point: CGPoint
    let color: Color
    let time: Date
}

struct CleaningPoint: Identifiable {
    let id = UUID()
    let point: CGPoint
    var cleaned: Bool
    var dwell: TimeInterval
}

struct CPProbePoint: Identifiable {
    let id = UUID()
    let point: CGPoint
    var tested: Bool
    var pass: Bool
}

struct DicingCutLine: Identifiable {
    let id = UUID()
    let start: CGPoint
    let end: CGPoint
    var completed: Bool
}

struct BondPad: Identifiable {
    let id = UUID()
    let point: CGPoint
    var connected: Bool
}

struct BondWire: Identifiable {
    let id = UUID()
    let from: CGPoint
    let to: CGPoint
}

struct FinalTestTarget: Identifiable {
    let id = UUID()
    let point: CGPoint
    var holdProgress: Double
    var completed: Bool
}

extension Array where Element == IonHit {
    func count(within window: TimeInterval, from now: Date) -> Int {
        filter { now.timeIntervalSince($0.time) <= window }.count
    }
}
