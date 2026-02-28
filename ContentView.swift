import SwiftUI

struct ContentView: View {
    private let diffusionTicker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    @StateObject private var viewModel = ProcessTutorialViewModel()
    @State private var hintAnimate = false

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
                            .offset(x: 10, y: 10)
                    }
                    instructionCard
                    controlRow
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
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
            .animation(.easeInOut(duration: 0.3), value: viewModel.completedSteps.count)
            .task {
                await runHintLoop()
            }
            .onChange(of: viewModel.currentStep) { _ in
                hintAnimate = false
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
                Text("積體電路製造")
                    .font(.headline)
                Text("第 \(viewModel.currentRound) 輪 · 步驟 \(viewModel.currentStep.rawValue) / \(ProcessStep.allCases.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var instructionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.currentStep.title)
                .font(.title3.bold())
            Text(viewModel.currentStep.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var controlRow: some View {
        HStack(spacing: 12) {
            Button("重置此步驟") {
                viewModel.resetCurrentStep()
            }
            .buttonStyle(.bordered)

            Spacer()

            Button(viewModel.currentStep == .cmp ? "完成製程" : "下一步") {
                viewModel.goToNextStep()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!viewModel.completedSteps.contains(viewModel.currentStep))
        }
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
        }
    }

    @MainActor
    private func runHintLoop() async {
        while !Task.isCancelled {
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
}
