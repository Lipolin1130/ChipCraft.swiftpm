import SwiftUI

struct ContentView: View {
    private let diffusionTicker = Timer.publish(every: TutorialTiming.tickInterval, on: .main, in: .common).autoconnect()
    private let endingVStackSpacing: CGFloat = 50

    @StateObject private var viewModel = ProcessTutorialViewModel()
    @State private var hintAnimate = false
    @State private var dicingHintEdge = 0
    @State private var dicingHintEdgeProgress: CGFloat = 0
    @State private var chipNameDraft = ""

    var body: some View {
        GeometryReader { geo in
            ZStack {
                cleanRoomBackground
                panelHeatOverlay

                VStack(spacing: 18) {
                    if viewModel.tutorialCompleted {
                        EndingScreenView(
                            viewModel: viewModel,
                            containerSize: geo.size,
                            spacing: endingVStackSpacing
                        ) {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                viewModel.restartTutorial()
                            }
                        }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        topStatus
                        WaferStageView(
                            viewModel: viewModel,
                            size: min(geo.size.width * 0.86, geo.size.height * 0.56)
                        )
                        .padding(.top, 36)
                        .overlay(alignment: .bottomTrailing) {
                            gestureHintBox
                                .overlay(alignment: .top) {
                                    Text(gestureHintText)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.blue.opacity(0.92))
                                        .multilineTextAlignment(.center)
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.78)
                                        .frame(width: 78)
                                        .offset(y: 54)
                                }
                                .offset(x: 10, y: 10)
                        }
                        .padding(.bottom, 20)
                        instructionCard
                        Spacer(minLength: 0)
                        progressFooter
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .onReceive(diffusionTicker) { _ in
                viewModel.handleDiffusionTick()
                viewModel.handleWetCleanTick()
                viewModel.handleIonTick()
                viewModel.handleLithographyTick()
                viewModel.handleFinalTestTick()
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
            .animation(.easeInOut(duration: 0.3), value: viewModel.completedSteps.count)
            .animation(.easeInOut(duration: 0.5), value: viewModel.tutorialCompleted)
            .overlay {
                if viewModel.showChipNamePrompt && !viewModel.tutorialCompleted {
                    chipNamePromptOverlay
                }
            }
            .overlay {
                if viewModel.showStepIntroCard && !viewModel.tutorialCompleted {
                    stepIntroOverlay
                }
            }
            .task {
                await runHintLoop()
            }
            .onChange(of: viewModel.currentStep) { _ in
                hintAnimate = false
                dicingHintEdge = 0
                dicingHintEdgeProgress = 0
            }
            .onChange(of: viewModel.showChipNamePrompt) { shown in
                if shown {
                    chipNameDraft = viewModel.chipCustomName
                }
            }
        }
    }

    private var cleanRoomBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.9, green: 0.95, blue: 0.98), Color(red: 0.76, green: 0.85, blue: 0.92)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ForEach(0..<24, id: \.self) { idx in
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: CGFloat((idx % 4) + 1) * 20, height: CGFloat((idx % 4) + 1) * 20)
                    .offset(x: CGFloat((idx * 37) % 340) - 160, y: CGFloat((idx * 59) % 700) - 330)
                    .blur(radius: 1.2)
            }
        }
    }

    private var panelHeatOverlay: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.red.opacity(0.22), Color.orange.opacity(0.12)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea()
            .opacity(viewModel.currentStep == .diffusion ? Double(viewModel.edgeHeat) : 0)
            .animation(.easeInOut(duration: 0.2), value: viewModel.edgeHeat)
            .allowsHitTesting(false)
    }

    private var topStatus: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(viewModel.phase.title)
                    .font(.headline)
                Text(statusSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var instructionCard: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.currentStep.title)
                    .font(.title3.bold())
                Text(viewModel.currentStep.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .id(viewModel.currentStep)
            .transition(
                .asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                )
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .animation(.easeInOut(duration: 0.28), value: viewModel.currentStep)
    }

    private var progressFooter: some View {
        let done = Double(viewModel.completedProgressCount)
        let total = Double(viewModel.totalProgressCount)
        let waferSteps = 7.0
        let packagingSteps = 6.0

        let round1Progress: Double = {
            if viewModel.phase == .wafer && viewModel.currentRound == 1 {
                return min(1, Double(viewModel.completedSteps.count) / waferSteps)
            }
            return 1
        }()

        let round2Progress: Double = {
            if viewModel.phase == .wafer {
                if viewModel.currentRound == 1 { return 0 }
                return min(1, Double(viewModel.completedSteps.count) / waferSteps)
            }
            return 1
        }()

        let packagingProgress: Double = {
            guard viewModel.phase == .packaging else { return 0 }
            return min(1, Double(viewModel.completedSteps.count) / packagingSteps)
        }()

        let stageProgresses: [(title: String, value: Double)] = [
            ("Manufacturing", round1Progress),
            ("Manufacturing", round2Progress),
            ("Packaging", packagingProgress)
        ]
        let activeStageIndex: Int = {
            if viewModel.phase == .packaging { return 2 }
            return viewModel.currentRound <= 1 ? 0 : 1
        }()
        let activeStage = stageProgresses[activeStageIndex]
        let activeDone = activeStage.value >= 0.999
        let activeTone: Color = activeDone ? .green : .blue

        return VStack(alignment: .leading, spacing: 10) {

            HStack(spacing: 7) {
                ForEach(0..<stageProgresses.count, id: \.self) { idx in
                    let isDone = stageProgresses[idx].value >= 0.999
                    let isCurrent = idx == activeStageIndex
                    let dotTone: Color = isDone ? .green : (isCurrent ? .blue : .gray.opacity(0.45))
                    Circle()
                        .fill(dotTone)
                        .frame(width: isCurrent ? 8 : 6, height: isCurrent ? 8 : 6)
                }
                
                Spacer()
                
                Text("\(Int(done)) / \(Int(total))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                Circle()
                    .fill(activeTone)
                    .frame(width: 8, height: 8)
                Text(activeStage.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 96, alignment: .leading)
                ProgressView(value: activeStage.value, total: 1.0)
                    .tint(activeTone)
            }
            .id(activeStageIndex)
            .transition(
                .asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)
                )
            )
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .animation(.easeInOut(duration: 0.28), value: viewModel.completedProgressCount)
        .animation(.easeInOut(duration: 0.35), value: activeStageIndex)
    }

    private var gestureHintBox: some View {
        VStack(spacing: 6) {
            gestureHintAnimation
                .frame(width: 34, height: 28)
        }
        .frame(width: 50, height: 50)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.blue.opacity(0.35), lineWidth: 1)
        )
    }

    private var gestureHintText: String {
        switch viewModel.currentStep {
        case .wetClean:
            return "Hold"
        case .deposition:
            return "Swipe Up"
        case .lithography:
            return "Hold"
        case .etching:
            return "Drag"
        case .ionImplantation:
            return "Tap"
        case .diffusion:
            return "Pinch Out"
        case .cmp:
            return "Scrub"
        case .cpTest:
            return "Tap"
        case .dicing:
            return "Draw"
        case .dieAttach:
            return "Drag"
        case .wireBond:
            return "Tap"
        case .molding:
            return "Tap"
        case .finalTest:
            return "Hold"
        }
    }

    @ViewBuilder
    private var gestureHintAnimation: some View {
        switch viewModel.currentStep {
        case .wetClean, .lithography:
            ZStack {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.blue)
                    .scaleEffect(hintAnimate ? 1.22 : 0.82)
                    .offset(y: hintAnimate ? -2 : 2)
            }
        case .deposition:
            ZStack {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.blue)
                    .offset(y: hintAnimate ? -8 : 8)
            }
        case .etching:
            ZStack {
                Image(systemName: "hand.draw.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)
                    .offset(x: hintAnimate ? 10 : -10)
            }
        case .ionImplantation:
            ZStack {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.blue)
                    .scaleEffect(hintAnimate ? 1.18 : 0.82)
            }
        case .diffusion:
            HStack(spacing: 4) {
                Image(systemName: "arrow.down.left.and.arrow.up.right.circle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)
                    .scaleEffect(hintAnimate ? 1 : 1.5)
            }
        case .cmp:
            ZStack {
                Image(systemName: "arrow.left.and.right.circle.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.blue)
                    .offset(x: hintAnimate ? 10 : -10)
            }
        case .cpTest, .molding, .wireBond:
            ZStack {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.blue)
                    .scaleEffect(hintAnimate ? 1.2 : 0.85)
            }
        case .dicing:
            ZStack {
                dicingHintSquare(edge: dicingHintEdge, edgeProgress: dicingHintEdgeProgress)
                    .frame(width: 22, height: 22)
                Image(systemName: "pencil.tip")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.blue)
                    .offset(dicingHintPencilOffset(edge: dicingHintEdge, progress: dicingHintEdgeProgress))
            }
        case .dieAttach:
            ZStack {
                Image(systemName: "hand.point.up.left.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.blue)
                    .offset(x: hintAnimate ? 9 : -9)
            }
        case .finalTest:
            ZStack {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)
                    .scaleEffect(hintAnimate ? 1.2 : 0.82)
            }
        }
    }

    private var statusSubtitle: String {
        switch viewModel.phase {
        case .wafer:
            return "Cycle \(viewModel.currentRound) · Step \(viewModel.currentStepOrderInPhase) of \(viewModel.phaseStepCount)"
        case .packaging:
                if viewModel.tutorialCompleted {
                    return "Packaging & Testing Completed"
                }
            
                return "Packaging Phase · Step \(viewModel.currentStepOrderInPhase) of \(viewModel.phaseStepCount)"
            }
    }

    private var chipNamePromptOverlay: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    viewModel.dismissChipNamePrompt()
                }

            VStack(alignment: .leading, spacing: 10) {
                Text("Give this chip a name")
                    .font(.headline)
                TextField("Enter Chip Model", text: $chipNameDraft)
                    .onChange(of: chipNameDraft) { newValue in
                        let uppercased = newValue.uppercased()
                        let limited = String(uppercased.prefix(ProcessTutorialViewModel.chipNameMaxLength))
                        if limited != newValue {
                            chipNameDraft = limited
                        }
                    }
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()

                HStack {
                    Spacer()
                    Button("Confirm") {
                        viewModel.submitChipName(chipNameDraft)
                    }
                    .buttonStyle(.borderedProminent)
                    .bold()
                }
            }
            .padding(14)
            .frame(maxWidth: 320)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 20)
        }
    }

    private var stepIntroOverlay: some View {
        ZStack {
            Color.black.opacity(0.32)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.currentStep.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(viewModel.currentStep.description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.92))
                Text("Gesture: \(viewModel.currentStep.gestureHint)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.indigo)

                HStack {
                    Spacer()
                    Button("Understand") {
                        viewModel.acknowledgeCurrentStepIntro()
                    }
                    .buttonStyle(.borderedProminent)
                    .bold()
                }
                .padding(.top, 2)
            }
            .padding(14)
            .frame(maxWidth: 340)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 20)
        }
    }

    @MainActor
    private func runHintLoop() async {
        while !Task.isCancelled {
            if viewModel.currentStep == .dicing {
                let edgeDurationMs: UInt64 = 650
                dicingHintEdge = 0
                dicingHintEdgeProgress = 0
                for edge in 0..<4 where !Task.isCancelled && viewModel.currentStep == .dicing {
                    dicingHintEdge = edge
                    dicingHintEdgeProgress = 0
                    withAnimation(.linear(duration: Double(edgeDurationMs) / 1000.0)) {
                        dicingHintEdgeProgress = 1
                    }
                    try? await Task.sleep(for: .milliseconds(Int(edgeDurationMs)))
                }
                continue
            }

            // Short active pulse.
            withAnimation(.easeInOut(duration: 0.3)) {
                hintAnimate = true
            }
            try? await Task.sleep(for: .milliseconds(250))

            // Longer idle phase, useful for long-press style hints.
            withAnimation(.easeInOut(duration: 0.7)) {
                hintAnimate = false
            }
            try? await Task.sleep(for: .milliseconds(900))
        }
    }

    @ViewBuilder
    private func dicingHintSquare(edge: Int, edgeProgress: CGFloat) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 4, y: 4))
                path.addLine(to: CGPoint(x: 4, y: 18))
            }
            .trim(from: 0, to: edge == 0 ? edgeProgress : (edge > 0 ? 1 : 0))
            .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))

            Path { path in
                path.move(to: CGPoint(x: 4, y: 18))
                path.addLine(to: CGPoint(x: 18, y: 18))
            }
            .trim(from: 0, to: edge == 1 ? edgeProgress : (edge > 1 ? 1 : 0))
            .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))

            Path { path in
                path.move(to: CGPoint(x: 18, y: 18))
                path.addLine(to: CGPoint(x: 18, y: 4))
            }
            .trim(from: 0, to: edge == 2 ? edgeProgress : (edge > 2 ? 1 : 0))
            .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))

            Path { path in
                path.move(to: CGPoint(x: 18, y: 4))
                path.addLine(to: CGPoint(x: 4, y: 4))
            }
            .trim(from: 0, to: edge == 3 ? edgeProgress : 0)
            .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private func dicingHintPencilOffset(edge: Int, progress: CGFloat) -> CGSize {
        let t = min(max(progress, 0), 1)
        switch edge {
        case 0: // left-top -> left-bottom
            return CGSize(width: -7, height: -7 + (14 * t))
        case 1: // left-bottom -> right-bottom
            return CGSize(width: -7 + (14 * t), height: 7)
        case 2: // right-bottom -> right-top
            return CGSize(width: 7, height: 7 - (14 * t))
        default: // right-top -> left-top
            return CGSize(width: 7 - (14 * t), height: -7)
        }
    }
}

struct EndingScreenView: View {
    @ObservedObject var viewModel: ProcessTutorialViewModel
    let containerSize: CGSize
    let spacing: CGFloat
    let onBack: () -> Void
    
    var body: some View {
        let titleSize = UIFont.preferredFont(forTextStyle: .largeTitle).pointSize
        let titleHeight = UIFont.preferredFont(forTextStyle: .largeTitle).lineHeight + 12
        let buttonHeight: CGFloat = 56
        let verticalPadding: CGFloat = 28
        let minimumWaferSize: CGFloat = 120

        // Keep layout stable: clamp spacing first, then size wafer from remaining height.
        let maxSpacing = max(
            0,
            (containerSize.height - titleHeight - buttonHeight - minimumWaferSize - (verticalPadding * 2)) / 2
        )
        let effectiveSpacing = min(spacing, maxSpacing)
        let waferHeightBudget = max(
            minimumWaferSize,
            containerSize.height - titleHeight - buttonHeight - (verticalPadding * 2) - (effectiveSpacing * 2)
        )
        let endingWaferSize = min(containerSize.width * 0.9, waferHeightBudget)

        VStack(spacing: 0) {
            Text("Congratulations")
                .font(.custom("Orbitron", size: titleSize))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 4)

            Spacer().frame(height: effectiveSpacing)

            WaferStageView(
                viewModel: viewModel,
                size: endingWaferSize
            )
            .allowsHitTesting(false)

            Spacer().frame(height: effectiveSpacing)

            Button("Back to Home") {
                onBack()
            }
            .bold()
            .buttonStyle(.borderedProminent)
            .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
        }
        .padding(.vertical, verticalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
struct EndingScreenViewPreview: PreviewProvider {
    static var previews: some View {
        EndingScreenPreviewHost()
            .previewDisplayName("Ending Screen Preview")
    }
}

private struct EndingScreenPreviewHost: View {
    // Adjust this value to tune ending page VStack spacing.
    private let previewSpacing: CGFloat = 100
    @StateObject private var vm = ProcessTutorialViewModel()
    @State private var configured = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.9, green: 0.95, blue: 0.98), Color(red: 0.76, green: 0.85, blue: 0.92)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                EndingScreenView(
                    viewModel: vm,
                    containerSize: geo.size,
                    spacing: previewSpacing,
                    onBack: {}
                )
            }
            .task {
                guard !configured else { return }
                configured = true
                vm.phase = .packaging
                vm.currentStep = .finalTest
                vm.tutorialCompleted = true
                vm.moldingApplied = true
                vm.moldingTextAnimationCompleted = true
                vm.chipCustomName = "CHIPCRAFT26"
                vm.cmpCoatingVisible = true
                vm.finalTestQualified = true
                vm.finalTestOverallProgress = 1
            }
        }
    }
}
#endif
