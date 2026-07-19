import SwiftUI

struct EndingScreenView: View {
    @ObservedObject var viewModel: ProcessTutorialViewModel
    let containerSize: CGSize
    let spacing: CGFloat
    let onBack: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        let titleSize = UIFont.preferredFont(forTextStyle: .largeTitle).pointSize
        let titleHeight = UIFont.preferredFont(forTextStyle: .largeTitle).lineHeight + 12
        let buttonHeight: CGFloat = 56
        let verticalPadding: CGFloat = 28
        let minimumWaferSize: CGFloat = 120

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
            Text(L10n.string("ending.congratulations", locale: locale))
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

            Button(L10n.string("button.back_home", locale: locale)) {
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
