import SwiftUI

@MainActor
protocol StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel: ProcessTutorialViewModel) -> AnyView
}

@MainActor
struct StepGestureStrategyFactory {
    static func make(for step: ProcessStep) -> any StepGestureStrategy {
        switch step {
        case .wetClean: return WetCleanGestureStrategy()
        case .deposition: return DepositionGestureStrategy()
        case .lithography: return LithographyGestureStrategy()
        case .etching: return EtchingGestureStrategy()
        case .ionImplantation: return IonImplantationGestureStrategy()
        case .diffusion: return DiffusionGestureStrategy()
        case .cmp: return CMPGestureStrategy()
        case .cpTest: return CPTestGestureStrategy()
        case .dicing: return DicingGestureStrategy()
        case .dieAttach: return DieAttachGestureStrategy()
        case .wireBond: return WireBondGestureStrategy()
        case .molding: return MoldingGestureStrategy()
        case .finalTest: return FinalTestGestureStrategy()
        }
    }
}

@MainActor
private struct WetCleanGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content
                .gesture(
                    LongPressGesture(
                        minimumDuration: TutorialTiming.wetCleanActivationPressDuration,
                        maximumDistance: .greatestFiniteMagnitude
                    )
                        .onChanged { _ in
                            vm.wetCleanLongPressChanged()
                            vm.wetCleanLongPressActivated()
                        }
                        .onEnded { _ in
                            vm.wetCleanLongPressEnded()
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let nozzlePoint = vm.normalizedPoint(value.location, in: waferRect)
                            let waterOffsetY = CGFloat(42.0) / max(waferRect.height, 1)
                            let waterPoint = CGPoint(
                                x: nozzlePoint.x,
                                y: max(nozzlePoint.y - waterOffsetY, 0.0)
                            )
                            let waterRadius = CGSize(
                                width: CGFloat(90.0) / max(waferRect.width, 1),
                                height: CGFloat(40.0) / max(waferRect.height, 1)
                            )
                            vm.wetCleanDragChanged(
                                nozzlePoint: nozzlePoint,
                                waterPoint: waterPoint,
                                waterRadius: waterRadius
                            )
                        }
                        .onEnded { _ in
                            vm.wetCleanDragEnded()
                        }
                )
        )
    }
}

@MainActor
private struct DepositionGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 20)
                    .onChanged { value in
                        vm.depositionDragChanged(translationHeight: value.translation.height)
                    }
                    .onEnded { value in
                        vm.depositionDragEnded(translationHeight: value.translation.height)
                    }
            )
        )
    }
}

@MainActor
private struct LithographyGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.onLongPressGesture(
                minimumDuration: TutorialTiming.lithographyPressDuration,
                maximumDistance: .greatestFiniteMagnitude,
                pressing: { isPressing in
                    if isPressing {
                        vm.lithographyLongPressChanged()
                    } else {
                        vm.lithographyLongPressCancelled()
                    }
                },
                perform: {
                    vm.lithographyLongPressEnded()
                }
            )
        )
    }
}

@MainActor
private struct EtchingGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.etchingDragChanged(to: point)
                    }
                    .onEnded { _ in
                        vm.etchingDragEnded()
                    }
            )
        )
    }
}

@MainActor
private struct IonImplantationGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.ionImplantationDragEnded(translation: value.translation, point: point)
                    }
            )
        )
    }
}

@MainActor
private struct DiffusionGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                MagnificationGesture()
                    .onChanged { scale in
                        vm.diffusionChanged(scale: scale)
                    }
                    .onEnded { _ in
                        vm.diffusionEnded()
                    }
            )
        )
    }
}

@MainActor
private struct CMPGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.cmpDragChanged(translation: value.translation, point: point)
                    }
            )
        )
    }
}

@MainActor
private struct CPTestGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.cpTestTap(at: point)
                    }
            )
        )
    }
}

@MainActor
private struct DicingGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.dicingDragChanged(to: point)
                    }
                    .onEnded { _ in
                        vm.dicingDragEnded()
                    }
            )
        )
    }
}

@MainActor
private struct DieAttachGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.dieAttachDragChanged(to: point)
                    }
                    .onEnded { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.dieAttachDragEnded(translation: value.translation, point: point)
                    }
            )
        )
    }
}

@MainActor
private struct WireBondGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        let point = vm.normalizedPoint(value.location, in: waferRect)
                        vm.wireBondTap(at: point)
                    }
            )
        )
    }
}

@MainActor
private struct MoldingGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.onTapGesture {
                vm.moldingTap()
            }
        )
    }
}

@MainActor
private struct FinalTestGestureStrategy: StepGestureStrategy {
    func apply(to content: AnyView, in waferRect: CGRect, viewModel vm: ProcessTutorialViewModel) -> AnyView {
        AnyView(
            content.overlay {
                GeometryReader { proxy in
                    MultiTouchCaptureView { points in
                        let rect = CGRect(origin: .zero, size: proxy.size)
                        let normalized = points.map { vm.normalizedPoint($0, in: rect) }
                        vm.finalTestTouchesChanged(points: normalized)
                    }
                    .background(Color.clear)
                    .allowsHitTesting(true)
                }
                .clipShape(Circle())
                .contentShape(Circle())
                .allowsHitTesting(true)
            }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { _ in
                            vm.finalTestTouchesChanged(points: [])
                        }
                )
        )
    }
}
