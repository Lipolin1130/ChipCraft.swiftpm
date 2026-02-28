import CoreGraphics
import Foundation
import SwiftUI

@MainActor
final class ProcessTutorialViewModel: ObservableObject {
    private let cleanDwellRequired: TimeInterval = 1.0
    private let etchGridSize = 28
    private let etchRemovalRadius: CGFloat = 0.12
    private let ionTargetHitRadius: CGFloat = 0.055
    private let ionMissLifetime: TimeInterval = 0.35
    private let diffusionTargetRange = 900...1100
    private let diffusionIncreasePerTick: Double = 0.02
    private let diffusionDecreasePerTick: Double = 0.015
    private let lithographyRequiredPressDuration: TimeInterval = 5.0

    let totalRounds = 2

    @Published var currentStep: ProcessStep = .wetClean
    @Published var currentRound = 1
    @Published var completedSteps: Set<ProcessStep> = []

    @Published var sprayActive = false
    @Published var dustOpacity = 1.0
    @Published var cleanPoints: [CleaningPoint] = []
    @Published var cleanModeEnabled = false
    @Published var sprayPosition = CGPoint(x: 0.5, y: 0.2)
    @Published var cleanHoverIndex: Int?
    @Published var cleanHoverLastTime: Date?

    @Published var depositionProgress: CGFloat = 0.0

    @Published var lithographyGlow = 0.0
    @Published var lithographyPatternOpacity = 0.0
    @Published var lithographyLightVisible = false
    @Published var lithographyPressing = false
    @Published var lithographyHoldProgress = 0.0
    @Published var finalCircuitVisible = false
    @Published var circuitTracesWhite: [CircuitTrace] = []
    @Published var circuitNodesWhite: [CGPoint] = []
    @Published var circuitCellsWhite: [CGRect] = []
    @Published var circuitTracesBlack: [CircuitTrace] = []
    @Published var circuitNodesBlack: [CGPoint] = []
    @Published var circuitCellsBlack: [CGRect] = []

    @Published var etchPoints: [CGPoint] = []
    @Published var etchRemovedCells: Set<Int> = []
    @Published var implantHits: [IonHit] = []
    @Published var ionTargets: [IonTarget] = []
    @Published var ionMissTaps: [IonMissTap] = []

    @Published var diffusionAmount: CGFloat = 0.0
    @Published var edgeHeat: CGFloat = 0.0
    @Published var currentTemperature = 0
    @Published var diffusionProgress: Double = 0

    @Published var scrubDistance: CGFloat = 0.0
    @Published var polishingHead = CGPoint(x: 0.5, y: 0.5)
    @Published var polishingAngle = 0.0
    @Published var cmpCoatingVisible = false

    private var lithographyPressStart: Date?

    let dustPoints: [CGPoint] = [
        CGPoint(x: 0.22, y: 0.28), CGPoint(x: 0.44, y: 0.19), CGPoint(x: 0.64, y: 0.25),
        CGPoint(x: 0.72, y: 0.37), CGPoint(x: 0.29, y: 0.56), CGPoint(x: 0.56, y: 0.47),
        CGPoint(x: 0.75, y: 0.62), CGPoint(x: 0.42, y: 0.69), CGPoint(x: 0.22, y: 0.72)
    ]

    init() {
        prepareWetCleanPoints()
        regenerateCircuitPattern(for: 1)
    }

    var totalProgressCount: Int {
        ProcessStep.allCases.count * totalRounds
    }

    var completedProgressCount: Int {
        (currentRound - 1) * ProcessStep.allCases.count + completedSteps.count
    }

    func markStepCompleted(_ step: ProcessStep) {
        guard !completedSteps.contains(step) else { return }
        completedSteps.insert(step)
    }

    func goToNextStep() {
        guard completedSteps.contains(currentStep) else { return }
        let leavingStep = currentStep
        if let next = ProcessStep(rawValue: currentStep.rawValue + 1) {
            if next == .lithography {
                regenerateCircuitPattern(for: currentRound)
            } else if next == .ionImplantation {
                prepareIonTargets()
            }
            currentStep = next
            clearTransientState(afterLeaving: leavingStep)
            return
        }

        if currentRound < totalRounds {
            currentRound += 1
            currentStep = .wetClean
            resetForNewRound()
        }
    }

    func resetCurrentStep() {
        resetStep(currentStep)
    }

    func handleDiffusionTick() {
        guard currentStep == .diffusion else { return }
        if diffusionProgress >= 1 || completedSteps.contains(.diffusion) {
            diffusionProgress = 1
            return
        }
        if diffusionTargetRange.contains(currentTemperature) {
            diffusionProgress = min(1, diffusionProgress + diffusionIncreasePerTick)
        } else {
            diffusionProgress = max(0, diffusionProgress - diffusionDecreasePerTick)
        }
        if diffusionProgress >= 1 {
            markStepCompleted(.diffusion)
        }
    }

    func handleWetCleanTick() {
        guard currentStep == .wetClean, cleanModeEnabled else { return }
        guard let index = cleanHoverIndex, cleanPoints.indices.contains(index) else { return }
        guard !cleanPoints[index].cleaned else { return }

        let now = Date()
        guard let last = cleanHoverLastTime else {
            cleanHoverLastTime = now
            return
        }

        cleanPoints[index].dwell += now.timeIntervalSince(last)
        cleanHoverLastTime = now

        if cleanPoints[index].dwell >= cleanDwellRequired {
            cleanPoints[index].cleaned = true
            cleanHoverIndex = nil
            cleanHoverLastTime = nil
            if cleanPoints.allSatisfy(\.cleaned) {
                markStepCompleted(.wetClean)
            }
        }
    }

    func handleIonTick() {
        guard !ionMissTaps.isEmpty else { return }
        let now = Date()
        ionMissTaps.removeAll { now.timeIntervalSince($0.time) > ionMissLifetime }
    }

    func handleLithographyTick() {
        guard currentStep == .lithography else { return }
        guard lithographyPressing else { return }
        guard !completedSteps.contains(.lithography) else {
            lithographyHoldProgress = 1
            return
        }

        let now = Date()
        if lithographyPressStart == nil {
            lithographyPressStart = now
        }

        let elapsed = now.timeIntervalSince(lithographyPressStart ?? now)
        let progress = min(max(elapsed / lithographyRequiredPressDuration, 0), 1)
        lithographyHoldProgress = progress
    }

    func wetCleanLongPressChanged() {
        sprayActive = true
    }

    func wetCleanLongPressActivated() {
        sprayActive = true
        cleanModeEnabled = true
        cleanHoverIndex = nil
        cleanHoverLastTime = nil
        withAnimation(.easeOut(duration: 0.4)) {
            dustOpacity = 0.0
        }
    }

    func wetCleanLongPressEnded() {
        sprayActive = false
    }

    func wetCleanDragChanged(nozzlePoint: CGPoint, waterPoint: CGPoint, waterRadius: CGSize) {
        sprayPosition = nozzlePoint
        logWetCleanMovement(nozzlePoint: nozzlePoint, waterPoint: waterPoint, waterRadius: waterRadius)
        guard cleanModeEnabled else { return }

        guard isInsideWafer(waterPoint) else {
            cleanHoverIndex = nil
            cleanHoverLastTime = nil
            return
        }

        if let index = nearestUncleanPointIndex(inWaterAt: waterPoint, radius: waterRadius) {
            if cleanHoverIndex != index {
                cleanHoverIndex = index
                cleanHoverLastTime = Date()
                print("WetClean hit point index=\(index), dwell=\(String(format: "%.2f", cleanPoints[index].dwell))s")
            }
        } else {
            cleanHoverIndex = nil
            cleanHoverLastTime = nil
        }
    }

    func wetCleanDragEnded() {
        cleanHoverIndex = nil
        cleanHoverLastTime = nil
    }

    func depositionDragChanged(translationHeight: CGFloat) {
        depositionProgress = min(max((-translationHeight) / 180, 0), 1)
    }

    func depositionDragEnded(translationHeight: CGFloat) {
        if translationHeight < -90 {
            withAnimation(.easeOut(duration: 0.35)) {
                depositionProgress = 1
            }
            markStepCompleted(.deposition)
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                depositionProgress = 0
            }
        }
    }

    func lithographyLongPressChanged() {
        guard currentStep == .lithography else { return }
        if lithographyPressStart == nil {
            lithographyPressStart = Date()
        }
        lithographyLightVisible = true
        lithographyPressing = true
        withAnimation(.easeInOut(duration: 0.2)) {
            lithographyGlow = 1
        }
    }

    func lithographyLongPressCancelled() {
        guard currentStep == .lithography else { return }
        lithographyLightVisible = false
        lithographyPressing = false
        lithographyPressStart = nil
        if !completedSteps.contains(.lithography) {
            lithographyHoldProgress = 0
        }
        withAnimation(.easeInOut(duration: 0.2)) {
            lithographyGlow = 0
        }
    }

    func lithographyLongPressEnded() {
        guard currentStep == .lithography else { return }
        guard !completedSteps.contains(.lithography) else { return }
        lithographyPressing = false
        lithographyPressStart = nil
        lithographyHoldProgress = 1
        withAnimation(.easeInOut(duration: 0.45)) {
            lithographyPatternOpacity = 0.82
        }
        markStepCompleted(.lithography)
    }

    func etchingDragChanged(to point: CGPoint) {
        guard isInsideWafer(point) else { return }
        etchPoints.append(point)
        markEtchRemovedCells(around: point)
        if etchRemovalProgress >= 0.999 {
            markStepCompleted(.etching)
        }
    }

    func etchingDragEnded() {
        if etchRemovalProgress >= 0.999 {
            markStepCompleted(.etching)
        }
    }

    func ionImplantationDragEnded(translation: CGSize, point: CGPoint) {
        guard translation.width.magnitude < 8, translation.height.magnitude < 8 else { return }
        guard isInsideWafer(point) else { return }

        if let hitIndex = nearestUnhitIonTargetIndex(to: point) {
            ionTargets[hitIndex].hit = true
            implantHits.append(IonHit(point: ionTargets[hitIndex].point, color: randomIonColor(), time: Date()))
            if ionTargets.allSatisfy(\.hit) {
                markStepCompleted(.ionImplantation)
            }
        } else {
            ionMissTaps.append(IonMissTap(point: point, time: Date()))
        }
    }

    func diffusionChanged(scale: CGFloat) {
        let d = min(max(scale - 1.0, 0), 1.0)
        diffusionAmount = d
        edgeHeat = min(d * 1.2, 1)
        currentTemperature = Int(d * 1500)
    }

    func diffusionEnded() {
        withAnimation(.easeOut(duration: 0.25)) {
            diffusionAmount = 0
            edgeHeat = 0
        }
        currentTemperature = 0
    }

    func cmpDragChanged(translation: CGSize, point: CGPoint) {
        polishingHead = point
        let movement = hypot(translation.width, translation.height)
        scrubDistance += movement * 0.04
        polishingAngle += Double(movement * 0.7)

        if scrubDistance > 260 {
            resetToMirrorSurface()
            cmpCoatingVisible = true
            markStepCompleted(.cmp)
        }
    }

    func normalizedPoint(_ point: CGPoint, in rect: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(point.x / rect.width, 0), 1),
            y: min(max(point.y / rect.height, 0), 1)
        )
    }

    private func resetStep(_ step: ProcessStep) {
        completedSteps.remove(step)

        switch step {
        case .wetClean:
            resetWetCleanState(preparePoints: true)
        case .deposition:
            depositionProgress = 0
        case .lithography:
            resetLithographyState(clearPatternOpacity: true)
            regenerateCircuitPattern(for: currentRound)
        case .etching:
            etchPoints = []
            etchRemovedCells = []
        case .ionImplantation:
            implantHits = []
            ionMissTaps = []
            prepareIonTargets()
        case .diffusion:
            diffusionAmount = 0
            edgeHeat = 0
            currentTemperature = 0
            diffusionProgress = 0
        case .cmp:
            scrubDistance = 0
            polishingHead = CGPoint(x: 0.5, y: 0.5)
            polishingAngle = 0
            cmpCoatingVisible = false
        }
    }

    private func resetForNewRound() {
        completedSteps.removeAll()
        resetWetCleanState(preparePoints: true)
        depositionProgress = 0
        resetLithographyState(clearPatternOpacity: true)
        etchPoints = []
        etchRemovedCells = []
        implantHits = []
        ionMissTaps = []
        ionTargets = []
        diffusionAmount = 0
        edgeHeat = 0
        currentTemperature = 0
        diffusionProgress = 0
        scrubDistance = 0
        polishingHead = CGPoint(x: 0.5, y: 0.5)
        polishingAngle = 0
        // Keep cmpCoatingVisible and finalCircuitVisible to continue into round 2.
    }

    private func generateCleaningPoints() -> [CleaningPoint] {
        let count = Int.random(in: 5...7)
        return Array(dustPoints.shuffled().prefix(count)).map { point in
            CleaningPoint(point: point, cleaned: false, dwell: 0)
        }
    }

    private func resetToMirrorSurface() {
        depositionProgress = 0
        etchPoints = []
        etchRemovedCells = []
        implantHits = []
        ionMissTaps = []
        ionTargets = []
        diffusionAmount = 0
        edgeHeat = 0
        currentTemperature = 0
        diffusionProgress = 0
        resetLithographyState(clearPatternOpacity: true)
        finalCircuitVisible = true
    }

    private func clearTransientState(afterLeaving step: ProcessStep) {
        switch step {
        case .wetClean:
            clearWetCleanTransientState()
        case .lithography:
            resetLithographyState(clearPatternOpacity: false)
        case .ionImplantation:
            ionMissTaps = []
        default:
            break
        }
    }

    private func resetWetCleanState(preparePoints: Bool) {
        dustOpacity = 1
        sprayActive = false
        cleanModeEnabled = false
        sprayPosition = CGPoint(x: 0.5, y: 0.2)
        cleanHoverIndex = nil
        cleanHoverLastTime = nil
        if preparePoints {
            prepareWetCleanPoints()
        }
    }

    private func clearWetCleanTransientState() {
        sprayActive = false
        cleanModeEnabled = false
        cleanHoverIndex = nil
        cleanHoverLastTime = nil
    }

    private func resetLithographyState(clearPatternOpacity: Bool) {
        lithographyGlow = 0
        lithographyLightVisible = false
        lithographyPressing = false
        lithographyHoldProgress = 0
        lithographyPressStart = nil
        if clearPatternOpacity {
            lithographyPatternOpacity = 0
        }
    }

    private func nearestUncleanPointIndex(inWaterAt point: CGPoint, radius: CGSize) -> Int? {
        cleanPoints.enumerated()
            .filter { !$0.element.cleaned }
            .min(by: { lhs, rhs in
                distance(lhs.element.point, point) < distance(rhs.element.point, point)
            })
            .flatMap { index, candidate in
                isInsideWaterEllipse(candidate.point, center: point, radius: radius) ? index : nil
            }
    }

    private func isInsideWafer(_ point: CGPoint) -> Bool {
        let dx = point.x - 0.5
        let dy = point.y - 0.5
        return sqrt(dx * dx + dy * dy) <= 0.5
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    private func isInsideWaterEllipse(_ point: CGPoint, center: CGPoint, radius: CGSize) -> Bool {
        guard radius.width > 0, radius.height > 0 else { return false }
        let nx = (point.x - center.x) / radius.width
        let ny = (point.y - center.y) / radius.height
        return (nx * nx + ny * ny) <= 1
    }

    private func prepareWetCleanPoints() {
        cleanPoints = generateCleaningPoints()
    }

    private func prepareIonTargets() {
        let count = Int.random(in: 5...8)
        var targets: [IonTarget] = []
        var attempts = 0
        while targets.count < count && attempts < 200 {
            attempts += 1
            let point = randomPointInCircle(radius: 0.4)
            let tooClose = targets.contains { distance($0.point, point) < 0.11 }
            if !tooClose {
                targets.append(IonTarget(point: point, hit: false))
            }
        }
        ionTargets = targets
        ionMissTaps = []
    }

    private func randomIonColor() -> Color {
        let palette: [Color] = [.cyan, .mint, .blue, .green, .yellow, .orange, .pink]
        return palette.randomElement() ?? .cyan
    }

    private func nearestUnhitIonTargetIndex(to point: CGPoint) -> Int? {
        ionTargets.enumerated()
            .filter { !$0.element.hit }
            .min(by: { distance($0.element.point, point) < distance($1.element.point, point) })
            .flatMap { idx, target in
                distance(target.point, point) <= ionTargetHitRadius ? idx : nil
            }
    }

    var etchRemovalProgress: CGFloat {
        let total = max(etchTotalCellCount, 1)
        return CGFloat(etchRemovedCells.count) / CGFloat(total)
    }

    private var etchTotalCellCount: Int {
        var count = 0
        for row in 0..<etchGridSize {
            for col in 0..<etchGridSize {
                let p = gridPoint(col: col, row: row)
                if isInsideWafer(p) { count += 1 }
            }
        }
        return count
    }

    private func markEtchRemovedCells(around point: CGPoint) {
        for row in 0..<etchGridSize {
            for col in 0..<etchGridSize {
                let p = gridPoint(col: col, row: row)
                guard isInsideWafer(p) else { continue }
                if distance(p, point) <= etchRemovalRadius {
                    etchRemovedCells.insert(row * etchGridSize + col)
                }
            }
        }
    }

    private func gridPoint(col: Int, row: Int) -> CGPoint {
        let step = 1.0 / CGFloat(etchGridSize - 1)
        return CGPoint(x: CGFloat(col) * step, y: CGFloat(row) * step)
    }

    private func regenerateCircuitPattern(for round: Int) {
        var traces: [CircuitTrace] = []
        var nodes: [CGPoint] = []
        var cells: [CGRect] = []

        let root = randomPointInCircle(radius: 0.1)
        var connectedNodes: [CGPoint] = [root]

        // Backbone: a few longer connected traces starting from the same root area.
        let backboneCount = Int.random(in: 3...5)
        for _ in 0..<backboneCount {
            let turns = Int.random(in: 6...10)
            var current = connectedNodes.randomElement() ?? root
            var points = [current]

            for _ in 0..<turns {
                let step = CGFloat.random(in: 0.06...0.14)
                let horizontal = Bool.random()
                let direction: CGFloat = Bool.random() ? 1 : -1
                var next = current
                if horizontal {
                    next.x += direction * step
                } else {
                    next.y += direction * step
                }
                next = clampToWafer(next, margin: 0.1)
                if distance(next, current) > 0.001 {
                    points.append(next)
                    connectedNodes.append(next)
                    current = next
                }
            }

            if points.count >= 2 {
                traces.append(CircuitTrace(points: points))
                nodes.append(contentsOf: points)
            }
        }

        // Branches: almost all start from existing connected nodes to keep one large network.
        let branchCount = Int.random(in: 12...20)
        for _ in 0..<branchCount {
            let turns = Int.random(in: 3...7)
            let startFromConnected = CGFloat.random(in: 0...1) < 0.9
            var current = startFromConnected
                ? (connectedNodes.randomElement() ?? root)
                : randomPointInCircle(radius: 0.35)
            var points = [current]

            for _ in 0..<turns {
                let step = CGFloat.random(in: 0.04...0.11)
                let horizontal = Bool.random()
                let direction: CGFloat = Bool.random() ? 1 : -1
                var next = current
                if horizontal {
                    next.x += direction * step
                } else {
                    next.y += direction * step
                }
                next = clampToWafer(next, margin: 0.1)
                if distance(next, current) > 0.001 {
                    points.append(next)
                    connectedNodes.append(next)
                    current = next
                }
            }

            if points.count >= 2 {
                traces.append(CircuitTrace(points: points))
                nodes.append(contentsOf: points)
            }
        }

        let cellCount = Int.random(in: 8...14)
        for _ in 0..<cellCount {
            let center = connectedNodes.randomElement() ?? randomPointInCircle(radius: 0.35)
            let w = CGFloat.random(in: 0.05...0.1)
            let h = CGFloat.random(in: 0.045...0.09)
            let clampedCenter = clampToWafer(center, margin: max(w, h) * 1.2)
            let rect = CGRect(x: clampedCenter.x - w / 2, y: clampedCenter.y - h / 2, width: w, height: h)
            cells.append(rect)
        }

        let dedupedNodes = dedupNodes(nodes)
        if round == 1 {
            circuitTracesWhite = traces
            circuitNodesWhite = dedupedNodes
            circuitCellsWhite = cells
        } else {
            circuitTracesBlack = traces
            circuitNodesBlack = dedupedNodes
            circuitCellsBlack = cells
        }
    }

    private func randomPointInCircle(radius: CGFloat) -> CGPoint {
        let angle = CGFloat.random(in: 0...(2 * .pi))
        let r = sqrt(CGFloat.random(in: 0...1)) * radius
        return CGPoint(x: 0.5 + cos(angle) * r, y: 0.5 + sin(angle) * r)
    }

    private func clampToWafer(_ point: CGPoint, margin: CGFloat) -> CGPoint {
        let dx = point.x - 0.5
        let dy = point.y - 0.5
        let distance = sqrt(dx * dx + dy * dy)
        let maxDistance = 0.5 - margin
        guard distance > maxDistance, distance > 0 else {
            return CGPoint(x: min(max(point.x, margin), 1 - margin), y: min(max(point.y, margin), 1 - margin))
        }
        let scale = maxDistance / distance
        return CGPoint(x: 0.5 + dx * scale, y: 0.5 + dy * scale)
    }

    private func dedupNodes(_ nodes: [CGPoint]) -> [CGPoint] {
        var result: [CGPoint] = []
        for node in nodes {
            let rounded = CGPoint(
                x: (node.x * 100).rounded() / 100,
                y: (node.y * 100).rounded() / 100
            )
            if !result.contains(where: { abs($0.x - rounded.x) < 0.001 && abs($0.y - rounded.y) < 0.001 }) {
                result.append(rounded)
            }
        }
        return result
    }

    private func logWetCleanMovement(nozzlePoint: CGPoint, waterPoint: CGPoint, waterRadius: CGSize) {
        guard currentStep == .wetClean else { return }
        let pointsDescription = cleanPoints.enumerated()
            .map { idx, p in
                "\(idx):(\(String(format: "%.3f", p.point.x)),\(String(format: "%.3f", p.point.y)))"
            }
            .joined(separator: " ")
        print(
            """
            WetClean move nozzle=(\(String(format: "%.3f", nozzlePoint.x)),\(String(format: "%.3f", nozzlePoint.y))) \
            waterCenter=(\(String(format: "%.3f", waterPoint.x)),\(String(format: "%.3f", waterPoint.y))) \
            waterRadius=(\(String(format: "%.3f", waterRadius.width)),\(String(format: "%.3f", waterRadius.height))) \
            cleanMode=\(cleanModeEnabled) points=[\(pointsDescription)]
            """
        )
    }
}
