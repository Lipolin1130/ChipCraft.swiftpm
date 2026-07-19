import SwiftUI

struct ContentView: View {
    @Binding var selectedLanguage: AppLanguage

    private let diffusionTicker = Timer.publish(every: TutorialTiming.tickInterval, on: .main, in: .common).autoconnect()
    private let endingVStackSpacing: CGFloat = 50

    @StateObject private var viewModel = ProcessTutorialViewModel()
    @State private var hintAnimate = false
    @State private var dicingHintEdge = 0
    @State private var dicingHintEdgeProgress: CGFloat = 0
    @State private var chipNameDraft = ""
    @State private var showHome = true
    @State private var showBlueprintPage = false
    @State private var stageIntro: StageIntro?
    @State private var stepDeepDive: ProcessStep?
    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { geo in
            ZStack {
                cleanRoomBackground
                panelHeatOverlay

                if showHome {
                    HomeStartView(selectedLanguage: $selectedLanguage) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            viewModel.restartTutorial()
                            showHome = false
                            showBlueprintPage = true
                            stageIntro = nil
                        }
                    }
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                } else if showBlueprintPage {
                    BlueprintIntroCardView {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            showBlueprintPage = false
                            stageIntro = .manufacturing
                        }
                    }
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                } else if let stageIntro {
                    StageIntroCardView(stage: stageIntro) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            self.stageIntro = nil
                        }
                    }
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                } else if let stepDeepDive {
                    StepDeepDiveCardView(step: stepDeepDive) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            self.stepDeepDive = nil
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                } else {
                    VStack(spacing: 18) {
                        if viewModel.tutorialCompleted {
                            EndingScreenView(
                                viewModel: viewModel,
                                containerSize: geo.size,
                                spacing: endingVStackSpacing
                            ) {
                                withAnimation(.easeInOut(duration: 0.35)) {
                                    viewModel.restartTutorial()
                                    showHome = true
                                    showBlueprintPage = false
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
                    .transition(.opacity)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .onReceive(diffusionTicker) { _ in
                guard !showHome && !showBlueprintPage && stageIntro == nil && stepDeepDive == nil else { return }
                viewModel.handleDiffusionTick()
                viewModel.handleWetCleanTick()
                viewModel.handleIonTick()
                viewModel.handleLithographyTick()
                viewModel.handleFinalTestTick()
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
            .animation(.easeInOut(duration: 0.3), value: viewModel.completedSteps.count)
            .animation(.easeInOut(duration: 0.5), value: viewModel.tutorialCompleted)
            .animation(.easeInOut(duration: 0.35), value: showHome)
            .animation(.easeInOut(duration: 0.35), value: showBlueprintPage)
            .animation(.easeInOut(duration: 0.35), value: stageIntro)
            .animation(.easeInOut(duration: 0.35), value: stepDeepDive)
            .overlay {
                if viewModel.showChipNamePrompt && !viewModel.tutorialCompleted && !showHome && !showBlueprintPage && stageIntro == nil && stepDeepDive == nil {
                    chipNamePromptOverlay
                }
            }
            .overlay {
                if viewModel.showStepIntroCard && !viewModel.tutorialCompleted && !showHome && !showBlueprintPage && stageIntro == nil && stepDeepDive == nil {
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
            .onChange(of: viewModel.phase) { phase in
                guard !showHome, !showBlueprintPage, !viewModel.tutorialCompleted, stepDeepDive == nil else { return }
                if phase == .packaging {
                    stageIntro = .packaging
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
                Text(L10n.string(viewModel.phase.titleKey, locale: locale))
                    .font(.headline)
            }
        }
    }

    private var instructionCard: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.string(viewModel.currentStep.titleKey, locale: locale))
                    .font(.title3.bold())
                Text(L10n.string(viewModel.currentStep.descriptionKey, locale: locale))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack {
                    Spacer()
                    Button(L10n.string("button.more", locale: locale)) {
                        withAnimation(.easeInOut(duration: 0.28)) {
                            stepDeepDive = viewModel.currentStep
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                }
            }
            .id(viewModel.currentStep)
            .transition(
                .asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                )
            )
        }
        .frame(maxWidth: .infinity, minHeight: 140, alignment: .leading)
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

        let stageProgresses: [(titleKey: String, value: Double)] = [
            ("progress.manufacturing", round1Progress),
            ("progress.manufacturing", round2Progress),
            ("progress.packaging", packagingProgress)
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
                
                Text(
                    "\(Int(done).formatted(.number.locale(locale))) / \(Int(total).formatted(.number.locale(locale)))"
                )
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                Circle()
                    .fill(activeTone)
                    .frame(width: 8, height: 8)
                Text(L10n.string(activeStage.titleKey, locale: locale))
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
        L10n.string(viewModel.currentStep.shortGestureHintKey, locale: locale)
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
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 8, height: 8)
                            .overlay {
                                Circle()
                                    .stroke(Color.white.opacity(0.55), lineWidth: 1)
                            }
                    }
                }
                .offset(y: hintAnimate ? 2 : -5)

                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .fill(Color.orange.opacity(hintAnimate ? 0.28 : 0))
                            .overlay {
                                Circle()
                                    .stroke(Color.orange.opacity(hintAnimate ? 0.95 : 0.25), lineWidth: 1.5)
                            }
                            .frame(width: 9, height: 9)
                    }
                }
                .offset(y: 10)
            }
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
                Text(L10n.string("chip_name.title", locale: locale))
                    .font(.headline)
                TextField(L10n.string("chip_name.placeholder", locale: locale), text: $chipNameDraft)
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
                    Button(L10n.string("button.confirm", locale: locale)) {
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
                Text(
                    L10n.string(
                        viewModel.stepIntroTitleOverrideKey ?? viewModel.currentStep.titleKey,
                        locale: locale
                    )
                )
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(
                    L10n.string(
                        viewModel.stepIntroBodyOverrideKey ?? viewModel.currentStep.descriptionKey,
                        locale: locale
                    )
                )
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.92))
                if viewModel.stepIntroTitleOverrideKey == nil {
                    Text(
                        String(
                            format: L10n.string("step_intro.gesture_format", locale: locale),
                            locale: locale,
                            L10n.string(viewModel.currentStep.gestureHintKey, locale: locale)
                        )
                    )
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.indigo)
                }

                HStack {
                    Spacer()
                    Button(L10n.string("button.understand", locale: locale)) {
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

            if viewModel.currentStep == .finalTest {
                withAnimation(.easeInOut(duration: 0.25)) {
                    hintAnimate = true
                }
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.easeInOut(duration: 0.25)) {
                    hintAnimate = false
                }
                try? await Task.sleep(for: .milliseconds(500))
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
