import CoreGraphics
import Foundation
import SwiftUI

@MainActor
final class ProcessTutorialViewModel: ObservableObject {
    static let chipNameMaxLength = 11

    private let waferSteps: [ProcessStep] = [.wetClean, .deposition, .lithography, .etching, .ionImplantation, .diffusion, .cmp]
    private let packagingSteps: [ProcessStep] = [.cpTest, .dicing, .dieAttach, .wireBond, .molding, .finalTest]
    private let cleanDwellRequired: TimeInterval = TutorialTiming.wetCleanPointDwellDuration
    private let etchGridSize = 28
    private let etchRemovalRadius: CGFloat = 0.12
    private let ionTargetHitRadius: CGFloat = 0.055
    private let ionMissLifetime: TimeInterval = TutorialTiming.ionMissLifetime
    private let diffusionTargetRange = TutorialTiming.diffusionTargetRangeCelsius
    private let diffusionIncreasePerTick: Double = TutorialTiming.diffusionProgressIncreasePerSecond * TutorialTiming.tickInterval
    private let diffusionDecreasePerTick: Double = TutorialTiming.diffusionProgressDecreasePerSecond * TutorialTiming.tickInterval
    private let lithographyRequiredPressDuration: TimeInterval = TutorialTiming.lithographyPressDuration
    private let finalTestTargetHoldRequired: TimeInterval = TutorialTiming.finalTestPerPointHoldDuration
    private let finalTestTargetHitRadius: CGFloat = 0.1
    private let finalTestRequiredTouchCount = 3
    private let dicingLineHitTolerance: CGFloat = 0.05
    private let dicingEdgeCoverageThreshold: CGFloat = 0.75
    private let dicingMaxFailedAttempts = 4
    private let dicingStrokeSeparator = CGPoint(x: -1, y: -1)
    private let dicingCutoutRect = CGRect(x: 0.42, y: 0.37, width: 0.16, height: 0.26)
    private let dicingPieceStoragePoint = CGPoint(x: 0.70, y: 0.30)
    private let wireBondBoardScaleX: CGFloat = 1.3
    private let wireBondBoardScaleY: CGFloat = 1.28
    private let wireBondPadOutset: CGFloat = 0.07
    private let wireBondZoomTarget: CGFloat = 2.3
    private let cmpOuterEdgeThreshold: CGFloat = 0.46

    let totalRounds = 2

    @Published var phase: TutorialPhase = .wafer
    @Published var currentStep: ProcessStep = .wetClean
    @Published var currentRound = 1
    @Published var completedSteps: Set<ProcessStep> = []
    @Published var tutorialCompleted = false
    @Published var showStepIntroCard = false
    @Published var stepInteractionEnabled = true
    @Published var stepIntroTitleOverrideKey: String?
    @Published var stepIntroBodyOverrideKey: String?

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
    @Published private(set) var cmpReachedOuterEdge = false

    @Published var cpProbePoints: [CPProbePoint] = []
    @Published var cpProbeContact: CGPoint?
    @Published var cpResultPass: Bool?
    @Published var cpWaveProgress: Double = 0.0

    @Published var dicingLines: [DicingCutLine] = []
    @Published var dicingTrail: [CGPoint] = []
    @Published var dicedMode = false
    @Published var dicingFailedAttempts = 0

    @Published var bondDiePosition = CGPoint(x: 0.28, y: 0.3)
    @Published var bondDiePlaced = false
    @Published var bondPads: [BondPad] = []
    @Published var bondWires: [BondWire] = []
    @Published var wireBondIntroProgress: Double = 1

    @Published var moldingApplied = false
    @Published var chipCustomName = ""
    @Published var showChipNamePrompt = false
    @Published var packagingFilmVisible = false
    @Published var moldingTextAnimationCompleted = false

    @Published var finalTestShaking = false
    @Published var finalTestPressure: Double = 0
    @Published var finalTestQualified = false
    @Published var finalTestTargets: [FinalTestTarget] = []
    @Published var finalTestOverallProgress: Double = 0

    private var lithographyPressStart: Date?
    private var dicingStrokeActive = false
    private var autoAdvanceTask: Task<Void, Never>?
    private var finalTestActiveIndices: Set<Int> = []

    let dustPoints: [CGPoint] = [
        CGPoint(x: 0.22, y: 0.28), CGPoint(x: 0.44, y: 0.19), CGPoint(x: 0.64, y: 0.25),
        CGPoint(x: 0.72, y: 0.37), CGPoint(x: 0.29, y: 0.56), CGPoint(x: 0.56, y: 0.47),
        CGPoint(x: 0.75, y: 0.62), CGPoint(x: 0.42, y: 0.69), CGPoint(x: 0.22, y: 0.72)
    ]

    init() {
        prepareWetCleanPoints()
        regenerateCircuitPattern(for: 1)
        prepareStepIntroIfNeeded()
    }

    var totalProgressCount: Int {
        (waferSteps.count * totalRounds) + packagingSteps.count
    }

    var completedProgressCount: Int {
        switch phase {
        case .wafer:
            return ((currentRound - 1) * waferSteps.count) + completedSteps.count
        case .packaging:
            return (waferSteps.count * totalRounds) + completedSteps.count
        }
    }

    var phaseStepCount: Int {
        switch phase {
        case .wafer: return waferSteps.count
        case .packaging: return packagingSteps.count
        }
    }

    var currentStepOrderInPhase: Int {
        switch phase {
        case .wafer:
            return (waferSteps.firstIndex(of: currentStep) ?? 0) + 1
        case .packaging:
            return (packagingSteps.firstIndex(of: currentStep) ?? 0) + 1
        }
    }

    var dicingCutoutRectNormalized: CGRect { dicingCutoutRect }
    var dicingPieceStoragePointNormalized: CGPoint { dicingPieceStoragePoint }
    var dieAttachTargetPointNormalized: CGPoint { CGPoint(x: dicingCutoutRect.midX, y: dicingCutoutRect.midY) }

    func markStepCompleted(_ step: ProcessStep) {
        guard !completedSteps.contains(step) else { return }
        completedSteps.insert(step)
        SoundPlayer.shared.playRoundComplete()
        scheduleAutoAdvanceIfNeeded(for: step)
    }

    func goToNextStep() {
        guard completedSteps.contains(currentStep) else { return }
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil
        if phase == .wafer {
            advanceWaferPhase()
        } else {
            advancePackagingPhase()
        }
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
            SoundPlayer.shared.triggerHoldCompletedHaptic()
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

    func handleFinalTestTick() {
        guard currentStep == .finalTest else { return }
        guard !finalTestQualified else { return }
        guard !finalTestActiveIndices.isEmpty else { return }

        for index in finalTestActiveIndices where finalTestTargets.indices.contains(index) {
            guard !finalTestTargets[index].completed else { continue }
            finalTestTargets[index].holdProgress = min(
                1.0,
                finalTestTargets[index].holdProgress + (TutorialTiming.tickInterval / finalTestTargetHoldRequired)
            )
            if finalTestTargets[index].holdProgress >= 1.0 {
                finalTestTargets[index].holdProgress = 1.0
                finalTestTargets[index].completed = true
                SoundPlayer.shared.triggerHoldCompletedHaptic()
            }
        }

        updateFinalTestOverallProgress()
        if finalTestOverallProgress >= 1.0 {
            finalTestQualified = true
            markStepCompleted(.finalTest)
        }
    }

    func handleLithographyTick() {
        guard currentStep == .lithography else { return }
        guard lithographyPressing else { return }
        guard !completedSteps.contains(.lithography) else {
            lithographyHoldProgress = 1
            lithographyPatternOpacity = 0.82
            return
        }

        let now = Date()
        if lithographyPressStart == nil {
            lithographyPressStart = now
        }

        let elapsed = now.timeIntervalSince(lithographyPressStart ?? now)
        let progress = min(max(elapsed / lithographyRequiredPressDuration, 0), 1)
        lithographyHoldProgress = progress
        lithographyPatternOpacity = 0.82 * progress
    }

    func finalTestTouchesChanged(points: [CGPoint]) {
        guard currentStep == .finalTest else { return }

        let previousActive = finalTestActiveIndices
        let touchedIndices: Set<Int> = Set(
            points.compactMap { nearestIncompleteFinalTestTargetIndex(to: $0) }
        )
        let requiredIndices = Set(finalTestTargets.indices)
        let isValidThreeFingerHold = points.count == finalTestRequiredTouchCount
            && requiredIndices.count == finalTestRequiredTouchCount
            && touchedIndices == requiredIndices
        let newActive = isValidThreeFingerHold ? requiredIndices : []
        let startedTouches = newActive.subtracting(previousActive)
        if !startedTouches.isEmpty {
            SoundPlayer.shared.triggerHoldStartHaptic()
        }

        let endedTouches = finalTestActiveIndices.subtracting(newActive)
        for index in endedTouches where finalTestTargets.indices.contains(index) {
            if !finalTestTargets[index].completed {
                // All three contacts must remain held continuously until the test completes.
                finalTestTargets[index].holdProgress = 0
            }
        }

        finalTestActiveIndices = newActive
        if points.isEmpty {
            finalTestActiveIndices.removeAll()
        }
        updateFinalTestOverallProgress()
    }

    func wetCleanLongPressChanged() {
        if !sprayActive {
            SoundPlayer.shared.triggerHoldStartHaptic()
        }
        sprayActive = true
    }

    func wetCleanLongPressActivated() {
        if !cleanModeEnabled {
            SoundPlayer.shared.triggerHoldCompletedHaptic()
        }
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
//        logWetCleanMovement(nozzlePoint: nozzlePoint, waterPoint: waterPoint, waterRadius: waterRadius)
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
        if !lithographyPressing {
            SoundPlayer.shared.triggerHoldStartHaptic()
            lithographyPressStart = Date()
            lithographyHoldProgress = 0
            lithographyPatternOpacity = 0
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
            lithographyPatternOpacity = 0
        }
        withAnimation(.easeInOut(duration: 0.2)) {
            lithographyGlow = 0
        }
    }

    func lithographyLongPressEnded() {
        guard currentStep == .lithography else { return }
        guard !completedSteps.contains(.lithography) else { return }
        SoundPlayer.shared.triggerHoldCompletedHaptic()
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
        if diffusionTargetRange.contains(currentTemperature) {
            SoundPlayer.shared.triggerDiffusionInRangeHaptic()
        }
    }

    func diffusionEnded() {
        withAnimation(.easeOut(duration: 0.25)) {
            diffusionAmount = 0
            edgeHeat = 0
        }
        currentTemperature = 0
    }

    func cmpDragChanged(translation: CGSize, point: CGPoint) {
        guard isInsideWafer(point) else { return }
        polishingHead = point
        if isNearWaferOuterEdge(point, threshold: cmpOuterEdgeThreshold) {
            cmpReachedOuterEdge = true
        }
        let movement = hypot(translation.width, translation.height)
        scrubDistance += movement * 0.04
        polishingAngle += Double(movement * 0.7)
        if movement > 0.4 {
            SoundPlayer.shared.triggerCMPScrubHaptic()
        }

        if scrubDistance > 260 && cmpReachedOuterEdge {
            resetToMirrorSurface()
            cmpCoatingVisible = true
            markStepCompleted(.cmp)
        }
    }

    func cpTestTap(at point: CGPoint) {
        guard currentStep == .cpTest else { return }
        guard let idx = nearestUntestedCPIndex(to: point) else { return }
        cpProbePoints[idx].tested = true
        let pass = Double.random(in: 0...1) < 0.5
        cpProbePoints[idx].pass = pass
        cpProbeContact = cpProbePoints[idx].point
        cpResultPass = pass
        cpWaveProgress = pass ? 1 : 0.55
        if cpProbePoints.allSatisfy(\.tested) {
            markStepCompleted(.cpTest)
        }
    }

    func dicingDragChanged(to point: CGPoint) {
        guard currentStep == .dicing else { return }
        guard isInsideWafer(point) else { return }

        if !dicingStrokeActive {
            if !dicingTrail.isEmpty {
                dicingTrail.append(dicingStrokeSeparator)
            }
            dicingStrokeActive = true
        }

        dicingTrail.append(point)
        markCompletedDicingLines(near: point)
        if dicingLines.allSatisfy(\.completed) {
            dicingTrail = []
            dicedMode = true
            dicingFailedAttempts = 0
            markStepCompleted(.dicing)
        }
    }

    func dicingDragEnded() {
        guard currentStep == .dicing else { return }
        guard dicingStrokeActive else { return }
        dicingStrokeActive = false

        completeDicingByEdgeCoverageIfNeeded()
        if dicingLines.allSatisfy(\.completed) {
            dicingTrail = []
            dicedMode = true
            dicingFailedAttempts = 0
            markStepCompleted(.dicing)
            return
        }

        dicingFailedAttempts += 1
        if dicingFailedAttempts >= dicingMaxFailedAttempts {
            // Re-check completion right before reset to avoid clearing a just-finished attempt.
            completeDicingByEdgeCoverageIfNeeded()
            if dicingLines.allSatisfy(\.completed) {
                dicingTrail = []
                dicedMode = true
                dicingFailedAttempts = 0
                markStepCompleted(.dicing)
            } else {
                resetDicingAttemptsAndDrawing()
            }
        }
    }

    func dieAttachDragChanged(to point: CGPoint) {
        guard currentStep == .dieAttach else { return }
        guard !bondDiePlaced else { return }
        bondDiePosition = point
    }

    func dieAttachDragEnded(translation: CGSize, point: CGPoint) {
        guard currentStep == .dieAttach else { return }
        guard translation.width.magnitude >= 8 || translation.height.magnitude >= 8 else { return }
        let target = dieAttachTargetPointNormalized
        if isNear(point, target, threshold: 0.11) {
            bondDiePlaced = true
            withAnimation(.easeOut(duration: 0.2)) {
                bondDiePosition = target
            }
            markStepCompleted(.dieAttach)
        }
    }

    func wireBondTap(at point: CGPoint) {
        guard currentStep == .wireBond else { return }
        guard wireBondIntroProgress >= 0.98 else { return }
        guard bondDiePlaced else { return }
        guard let idx = nearestUnconnectedPad(to: point) else { return }
        bondPads[idx].connected = true
        let pad = bondPads[idx].point
        bondWires.append(BondWire(from: axisAlignedBoardAnchor(for: pad), to: pad))
        if bondPads.allSatisfy(\.connected) {
            markStepCompleted(.wireBond)
        }
    }

    func moldingTap() {
        guard currentStep == .molding else { return }
        guard chipCustomName.isEmpty else { return }
        guard !showChipNamePrompt else { return }
        moldingApplied = true
        packagingFilmVisible = true
        showChipNamePrompt = true
    }

    func submitChipName(_ rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        let limited = String(trimmed.prefix(Self.chipNameMaxLength))
        guard !limited.isEmpty else { return }
        chipCustomName = limited
        moldingTextAnimationCompleted = false
        showChipNamePrompt = false
    }

    func dismissChipNamePrompt() {
        showChipNamePrompt = false
    }

    func acknowledgeCurrentStepIntro() {
        showStepIntroCard = false
        stepInteractionEnabled = true
        stepIntroTitleOverrideKey = nil
        stepIntroBodyOverrideKey = nil
    }

    func restartTutorial() {
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil

        phase = .wafer
        currentStep = .wetClean
        currentRound = 1
        completedSteps.removeAll()
        tutorialCompleted = false

        resetWetCleanState(preparePoints: true)
        depositionProgress = 0
        resetLithographyState(clearPatternOpacity: true)
        finalCircuitVisible = false
        circuitTracesWhite = []
        circuitNodesWhite = []
        circuitCellsWhite = []
        circuitTracesBlack = []
        circuitNodesBlack = []
        circuitCellsBlack = []
        regenerateCircuitPattern(for: 1)

        etchPoints = []
        etchRemovedCells = []
        implantHits = []
        ionTargets = []
        ionMissTaps = []
        diffusionAmount = 0
        edgeHeat = 0
        currentTemperature = 0
        diffusionProgress = 0
        scrubDistance = 0
        polishingHead = CGPoint(x: 0.5, y: 0.5)
        polishingAngle = 0
        cmpReachedOuterEdge = false
        cmpCoatingVisible = false

        cpProbePoints = []
        cpProbeContact = nil
        cpResultPass = nil
        cpWaveProgress = 0
        prepareDicingState()
        bondDiePosition = dicingPieceStoragePointNormalized
        bondDiePlaced = false
        bondPads = []
        bondWires = []
        wireBondIntroProgress = 1

        moldingApplied = false
        chipCustomName = ""
        showChipNamePrompt = false
        packagingFilmVisible = false
        moldingTextAnimationCompleted = false

        finalTestShaking = false
        finalTestPressure = 0
        finalTestQualified = false
        finalTestTargets = []
        finalTestOverallProgress = 0
        finalTestActiveIndices.removeAll()
        stepIntroTitleOverrideKey = nil
        stepIntroBodyOverrideKey = nil

        prepareStepIntroIfNeeded()
    }

    func moldingTextAnimationDidFinish() {
        guard currentStep == .molding else { return }
        guard moldingApplied else { return }
        guard !chipCustomName.isEmpty else { return }
        guard !moldingTextAnimationCompleted else { return }
        moldingTextAnimationCompleted = true
        markStepCompleted(.molding)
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
            cmpReachedOuterEdge = false
            cmpCoatingVisible = false
        case .cpTest:
            prepareCPTestPoints()
        case .dicing:
            prepareDicingState()
        case .dieAttach:
            prepareDieAttachState()
        case .wireBond:
            prepareWireBondState(resetExistingConnections: true)
        case .molding:
            moldingApplied = false
            chipCustomName = ""
            showChipNamePrompt = false
            moldingTextAnimationCompleted = false
        case .finalTest:
            prepareFinalTestState()
        }
        prepareStepIntroIfNeeded()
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
        cmpReachedOuterEdge = false
        // Keep cmpCoatingVisible and finalCircuitVisible to continue into round 2.
    }

    private func scheduleAutoAdvanceIfNeeded(for step: ProcessStep) {
        autoAdvanceTask?.cancel()
        let delay = step == .finalTest ? TutorialTiming.finalTestAutoAdvanceDelay : TutorialTiming.autoAdvanceDelay
        autoAdvanceTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(Int(delay * 1000)))
            guard !Task.isCancelled else { return }
            guard self.currentStep == step else { return }
            guard self.completedSteps.contains(step) else { return }
            self.goToNextStep()
        }
    }

    private func prepareStepIntroIfNeeded() {
        let isRoundTwoEntry = phase == .wafer && currentRound == 2 && currentStep == .wetClean
        if isRoundTwoEntry {
            stepIntroTitleOverrideKey = "step_intro.scale.title"
            stepIntroBodyOverrideKey = "step_intro.scale.body"
            showStepIntroCard = true
            stepInteractionEnabled = false
            return
        }

        stepIntroTitleOverrideKey = nil
        stepIntroBodyOverrideKey = nil
        let shouldShow = !(phase == .wafer && currentRound >= 2)
        showStepIntroCard = shouldShow
        stepInteractionEnabled = !shouldShow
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
        case .diffusion:
            // Ensure thermal visuals never leak into the next step (e.g., CMP auto-advance).
            diffusionAmount = 0
            edgeHeat = 0
            currentTemperature = 0
        case .finalTest:
            finalTestShaking = false
        default:
            break
        }
    }

    private func advanceWaferPhase() {
        let leavingStep = currentStep
        guard let currentIndex = waferSteps.firstIndex(of: currentStep) else { return }

        if currentIndex < waferSteps.count - 1 {
            let next = waferSteps[currentIndex + 1]
            if next == .lithography {
                regenerateCircuitPattern(for: currentRound)
            } else if next == .ionImplantation {
                prepareIonTargets()
            }
            currentStep = next
            clearTransientState(afterLeaving: leavingStep)
            prepareStepIntroIfNeeded()
            return
        }

        if currentRound < totalRounds {
            currentRound += 1
            currentStep = .wetClean
            resetForNewRound()
            prepareStepIntroIfNeeded()
        } else {
            enterPackagingPhase()
        }
    }

    private func advancePackagingPhase() {
        let leavingStep = currentStep
        guard let currentIndex = packagingSteps.firstIndex(of: currentStep) else { return }

        if currentIndex < packagingSteps.count - 1 {
            currentStep = packagingSteps[currentIndex + 1]
            preparePackagingStep(currentStep)
            clearTransientState(afterLeaving: leavingStep)
            prepareStepIntroIfNeeded()
        } else {
            tutorialCompleted = true
        }
    }

    private func enterPackagingPhase() {
        phase = .packaging
        currentStep = .cpTest
        completedSteps.removeAll()
        packagingFilmVisible = false
        preparePackagingStep(.cpTest)
        prepareStepIntroIfNeeded()
    }

    private func preparePackagingStep(_ step: ProcessStep) {
        switch step {
        case .cpTest:
            prepareCPTestPoints()
            cpResultPass = nil
            cpWaveProgress = 0
            packagingFilmVisible = false
        case .dicing:
            prepareDicingState()
        case .dieAttach:
            prepareDieAttachState()
        case .wireBond:
            prepareWireBondState(resetExistingConnections: true)
        case .molding:
            moldingApplied = false
            showChipNamePrompt = false
            moldingTextAnimationCompleted = false
        case .finalTest:
            prepareFinalTestState()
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

    private func isNearWaferOuterEdge(_ point: CGPoint, threshold: CGFloat) -> Bool {
        let dx = point.x - 0.5
        let dy = point.y - 0.5
        let radius = sqrt(dx * dx + dy * dy)
        return radius >= threshold && radius <= 0.5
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
            let point = randomPointInCircle(radius: 0.28)
            let tooClose = targets.contains { distance($0.point, point) < 0.11 }
            if !tooClose {
                targets.append(IonTarget(point: point, hit: false))
            }
        }
        ionTargets = targets
        ionMissTaps = []
    }

    private func prepareCPTestPoints() {
        let count = Int.random(in: 5...8)
        var points: [CPProbePoint] = []
        var attempts = 0
        while points.count < count && attempts < 260 {
            attempts += 1
            let p = randomPointInCircle(radius: 0.34)
            let tooClose = points.contains { distance($0.point, p) < 0.1 }
            if !tooClose {
                points.append(CPProbePoint(point: p, tested: false, pass: false))
            }
        }
        cpProbePoints = points
        cpProbeContact = nil
        cpResultPass = nil
    }

    private func prepareFinalTestState() {
        finalTestShaking = false
        finalTestPressure = 0
        finalTestQualified = false
        finalTestOverallProgress = 0
        finalTestActiveIndices.removeAll()

        let cardinalPoints = finalTestCardinalPadPoints()
        let selected = Array(cardinalPoints.shuffled().prefix(min(3, cardinalPoints.count)))
        finalTestTargets = selected.map { FinalTestTarget(point: $0, holdProgress: 0, completed: false) }
    }

    private func finalTestCardinalPadPoints() -> [CGPoint] {
        // Prefer one representative point from each side (top/right/bottom/left).
        guard !bondPads.isEmpty else {
            return [
                CGPoint(x: 0.5, y: 0.34), // top
                CGPoint(x: 0.66, y: 0.5), // right
                CGPoint(x: 0.5, y: 0.66), // bottom
                CGPoint(x: 0.34, y: 0.5) // left
            ]
        }

        let sortedByY = bondPads.sorted { $0.point.y < $1.point.y }
        let sortedByX = bondPads.sorted { $0.point.x < $1.point.x }

        guard
            let top = sortedByY.first?.point,
            let bottom = sortedByY.last?.point,
            let left = sortedByX.first?.point,
            let right = sortedByX.last?.point
        else {
            return [
                CGPoint(x: 0.5, y: 0.34),
                CGPoint(x: 0.66, y: 0.5),
                CGPoint(x: 0.5, y: 0.66),
                CGPoint(x: 0.34, y: 0.5)
            ]
        }

        return [top, right, bottom, left]
    }

    private func nearestIncompleteFinalTestTargetIndex(to point: CGPoint) -> Int? {
        finalTestTargets.enumerated()
            .filter { !$0.element.completed }
            .min(by: { distance($0.element.point, point) < distance($1.element.point, point) })
            .flatMap { idx, target in
                distance(target.point, point) <= finalTestTargetHitRadius ? idx : nil
            }
    }

    private func updateFinalTestOverallProgress() {
        guard !finalTestTargets.isEmpty else {
            finalTestOverallProgress = 0
            return
        }
        let sum = finalTestTargets.reduce(0.0) { $0 + min(max($1.holdProgress, 0), 1) }
        finalTestOverallProgress = min(1.0, sum / Double(finalTestTargets.count))
    }

    private func nearestUntestedCPIndex(to point: CGPoint) -> Int? {
        cpProbePoints.enumerated()
            .filter { !$0.element.tested }
            .min(by: { distance($0.element.point, point) < distance($1.element.point, point) })
            .flatMap { idx, target in
                distance(target.point, point) <= 0.08 ? idx : nil
            }
    }

    private func prepareDicingState() {
        dicingTrail = []
        dicedMode = false
        dicingFailedAttempts = 0
        dicingStrokeActive = false
        let left = dicingCutoutRect.minX
        let right = dicingCutoutRect.maxX
        let top = dicingCutoutRect.minY
        let bottom = dicingCutoutRect.maxY
        dicingLines = [
            // Cut out one vertical rectangle die (height > width).
            DicingCutLine(start: CGPoint(x: left, y: top), end: CGPoint(x: right, y: top), completed: false),
            DicingCutLine(start: CGPoint(x: right, y: top), end: CGPoint(x: right, y: bottom), completed: false),
            DicingCutLine(start: CGPoint(x: right, y: bottom), end: CGPoint(x: left, y: bottom), completed: false),
            DicingCutLine(start: CGPoint(x: left, y: bottom), end: CGPoint(x: left, y: top), completed: false)
        ]
    }

    var dicingStrokeSegments: [[CGPoint]] {
        var segments: [[CGPoint]] = []
        var current: [CGPoint] = []

        for point in dicingTrail {
            if point.x < 0 || point.y < 0 {
                if !current.isEmpty {
                    segments.append(current)
                    current = []
                }
                continue
            }
            current.append(point)
        }
        if !current.isEmpty {
            segments.append(current)
        }
        return segments
    }

    private func markCompletedDicingLines(near point: CGPoint) {
        for index in dicingLines.indices where !dicingLines[index].completed {
            if pointToSegmentDistance(point, dicingLines[index].start, dicingLines[index].end) <= dicingLineHitTolerance {
                let ratio = edgeCoverageRatio(for: dicingLines[index])
                if ratio >= dicingEdgeCoverageThreshold {
                    dicingLines[index].completed = true
                }
            }
        }
    }

    private func completeDicingByEdgeCoverageIfNeeded() {
        guard !dicingLines.isEmpty, !dicingTrail.isEmpty else { return }

        let coveredEdges = dicingLines.filter { edgeCoverageRatio(for: $0) >= dicingEdgeCoverageThreshold }
        if coveredEdges.count == dicingLines.count {
            for i in dicingLines.indices {
                dicingLines[i].completed = true
            }
        }
    }

    private func resetDicingAttemptsAndDrawing() {
        dicingTrail = []
        dicingFailedAttempts = 0
        dicingStrokeActive = false
        dicedMode = false
        completedSteps.remove(.dicing)
        for index in dicingLines.indices {
            dicingLines[index].completed = false
        }
    }

    private func edgeCoverageRatio(for line: DicingCutLine) -> CGFloat {
        let segments = dicingStrokeSegments
        guard !segments.isEmpty else { return 0 }

        let ax = line.start.x
        let ay = line.start.y
        let bx = line.end.x
        let by = line.end.y
        let abx = bx - ax
        let aby = by - ay
        let ab2 = abx * abx + aby * aby
        guard ab2 > 0 else { return 0 }

        var bestSpan: CGFloat = 0
        for segment in segments {
            var minT: CGFloat = 1
            var maxT: CGFloat = 0
            var hit = false

            for p in segment {
                let distance = pointToSegmentDistance(p, line.start, line.end)
                guard distance <= dicingLineHitTolerance else { continue }

                let apx = p.x - ax
                let apy = p.y - ay
                let t = max(0, min(1, (apx * abx + apy * aby) / ab2))
                minT = min(minT, t)
                maxT = max(maxT, t)
                hit = true
            }

            if hit {
                bestSpan = max(bestSpan, max(0, min(1, maxT - minT)))
            }
        }
        return bestSpan
    }

    private func prepareDieAttachState() {
        bondDiePosition = dicingPieceStoragePointNormalized
        bondDiePlaced = false
        prepareWireBondState(resetExistingConnections: true)
    }

    private func prepareWireBondState(resetExistingConnections: Bool) {
        if bondDiePlaced {
            bondDiePosition = dieAttachTargetPointNormalized
        }
        if !resetExistingConnections {
            wireBondIntroProgress = 1
            return
        }
        let center = dieAttachTargetPointNormalized
        let boardWidth = dicingCutoutRect.width * wireBondBoardScaleX * wireBondZoomTarget
        let boardHeight = dicingCutoutRect.height * wireBondBoardScaleY * wireBondZoomTarget
        let boardMinX = center.x - boardWidth / 2
        let boardMaxX = center.x + boardWidth / 2
        let boardMinY = center.y - boardHeight / 2
        let boardMaxY = center.y + boardHeight / 2

        let topBottomXs = (1...4).map { i in
            boardMinX + (boardWidth * (CGFloat(i) / 5.0))
        }
        let leftRightYs = (1...4).map { i in
            boardMinY + (boardHeight * (CGFloat(i) / 5.0))
        }

        bondWires = []
        var pads: [BondPad] = []
        // Top (4)
        pads.append(contentsOf: topBottomXs.map { x in
            BondPad(point: CGPoint(x: x, y: boardMinY - wireBondPadOutset), connected: false)
        })
        // Right (4)
        pads.append(contentsOf: leftRightYs.map { y in
            BondPad(point: CGPoint(x: boardMaxX + wireBondPadOutset, y: y), connected: false)
        })
        // Bottom (4)
        pads.append(contentsOf: topBottomXs.reversed().map { x in
            BondPad(point: CGPoint(x: x, y: boardMaxY + wireBondPadOutset), connected: false)
        })
        // Left (4)
        pads.append(contentsOf: leftRightYs.reversed().map { y in
            BondPad(point: CGPoint(x: boardMinX - wireBondPadOutset, y: y), connected: false)
        })
        bondPads = pads

        // Intro: board + die settle into wire-bond position.
        wireBondIntroProgress = 0
        withAnimation(.easeOut(duration: 0.65)) {
            wireBondIntroProgress = 1
        }
    }

    private func nearestUnconnectedPad(to point: CGPoint) -> Int? {
        bondPads.enumerated()
            .filter { !$0.element.connected }
            .min(by: { distance($0.element.point, point) < distance($1.element.point, point) })
            .flatMap { idx, pad in
                distance(pad.point, point) <= 0.08 ? idx : nil
            }
    }

    private func axisAlignedBoardAnchor(for pad: CGPoint) -> CGPoint {
        let center = dieAttachTargetPointNormalized
        let boardWidth = dicingCutoutRect.width * wireBondBoardScaleX * wireBondZoomTarget
        let boardHeight = dicingCutoutRect.height * wireBondBoardScaleY * wireBondZoomTarget
        let minX = center.x - boardWidth / 2
        let maxX = center.x + boardWidth / 2
        let minY = center.y - boardHeight / 2
        let maxY = center.y + boardHeight / 2

        let dx = pad.x - center.x
        let dy = pad.y - center.y
        if abs(dy) >= abs(dx) {
            // Top / bottom: vertical line.
            return CGPoint(x: pad.x, y: dy < 0 ? minY : maxY)
        } else {
            // Left / right: horizontal line.
            return CGPoint(x: dx < 0 ? minX : maxX, y: pad.y)
        }
    }

    private func isNear(_ a: CGPoint, _ b: CGPoint, threshold: CGFloat) -> Bool {
        distance(a, b) <= threshold
    }

    private func pointToSegmentDistance(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let abx = b.x - a.x
        let aby = b.y - a.y
        let apx = p.x - a.x
        let apy = p.y - a.y
        let ab2 = abx * abx + aby * aby
        guard ab2 > 0 else { return distance(p, a) }
        let t = max(0, min(1, (apx * abx + apy * aby) / ab2))
        let proj = CGPoint(x: a.x + abx * t, y: a.y + aby * t)
        return distance(p, proj)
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

        let root = randomPointInCircle(radius: 0.16)
        var connectedNodes: [CGPoint] = [root]

        // Backbone: a few longer connected traces starting from the same root area.
        let backboneCount = Int.random(in: 4...6)
        for _ in 0..<backboneCount {
            let turns = Int.random(in: 6...9)
            var current = connectedNodes.randomElement() ?? root
            var points = [current]

            for _ in 0..<turns {
                let step = CGFloat.random(in: 0.05...0.12)
                let moveVertical = Double.random(in: 0...1) < 0.8
                let direction: CGFloat = Bool.random() ? 1 : -1
                var next = current
                if moveVertical {
                    next.y += direction * step
                } else {
                    next.x += direction * step * 0.6
                }
                next = clampToWafer(next, margin: 0.06)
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
        let branchCount = Int.random(in: 14...20)
        for _ in 0..<branchCount {
            let turns = Int.random(in: 3...6)
            let startFromConnected = CGFloat.random(in: 0...1) < 0.9
            var current = startFromConnected
                ? (connectedNodes.randomElement() ?? root)
                : randomPointInCircle(radius: 0.42)
            var points = [current]

            for _ in 0..<turns {
                let step = CGFloat.random(in: 0.035...0.095)
                let moveVertical = Double.random(in: 0...1) < 0.78
                let direction: CGFloat = Bool.random() ? 1 : -1
                var next = current
                if moveVertical {
                    next.y += direction * step
                } else {
                    next.x += direction * step * 0.6
                }
                next = clampToWafer(next, margin: 0.06)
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

        let cellCount = Int.random(in: 10...16)
        for _ in 0..<cellCount {
            let center = connectedNodes.randomElement() ?? randomPointInCircle(radius: 0.42)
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

//    private func logWetCleanMovement(nozzlePoint: CGPoint, waterPoint: CGPoint, waterRadius: CGSize) {
//        guard currentStep == .wetClean else { return }
//        let pointsDescription = cleanPoints.enumerated()
//            .map { idx, p in
//                "\(idx):(\(String(format: "%.3f", p.point.x)),\(String(format: "%.3f", p.point.y)))"
//            }
//            .joined(separator: " ")
//    }
}
