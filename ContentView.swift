import SwiftUI

struct ContentView: View {
    private let diffusionTicker = Timer.publish(every: TutorialTiming.tickInterval, on: .main, in: .common).autoconnect()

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
            .overlay {
                ShakeDetectorView {
                    guard viewModel.currentStep == .finalTest else { return }
                    viewModel.finalTestShakeDetected()
                    DispatchQueue.main.asyncAfter(deadline: .now() + TutorialTiming.finalTestShakePulseDuration) {
                        viewModel.finalTestShakeEnded()
                    }
                }
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
            }
            .overlay {
                if viewModel.showChipNamePrompt {
                    chipNamePromptOverlay
                }
            }
            .overlay {
                if viewModel.showStepIntroCard {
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

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("目前進度")
                    .font(.footnote.weight(.semibold))
                Spacer()
                Text("\(Int(done)) / \(Int(total))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: done, total: total)
                .tint(.blue)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
            return "Shake"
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
                Image(systemName: "iphone.radiowaves.left.and.right")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)
                    .rotationEffect(.degrees(hintAnimate ? 12 : -12))
            }
        }
    }

    private var statusSubtitle: String {
        switch viewModel.phase {
        case .wafer:
            return "第 \(viewModel.currentRound) 輪 · 步驟 \(viewModel.currentStepOrderInPhase) / \(viewModel.phaseStepCount)"
        case .packaging:
            if viewModel.tutorialCompleted {
                return "封裝與測試完成"
            }
            return "封裝階段 · 步驟 \(viewModel.currentStepOrderInPhase) / \(viewModel.phaseStepCount)"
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
                Text("幫這顆晶片取一個名字吧")
                    .font(.headline)
                TextField("輸入名稱", text: $chipNameDraft)
                    .onChange(of: chipNameDraft) { newValue in
                        let limited = String(newValue.prefix(ProcessTutorialViewModel.chipNameMaxLength))
                        if limited != newValue {
                            chipNameDraft = limited
                        }
                    }

                HStack {
                    Spacer()
                    Button("略過") {
                        viewModel.dismissChipNamePrompt()
                    }
                    .buttonStyle(.bordered)
                    Button("確認") {
                        viewModel.submitChipName(chipNameDraft)
                    }
                    .buttonStyle(.borderedProminent)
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
