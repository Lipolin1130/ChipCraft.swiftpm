import SwiftUI

struct WaferStageView: View {
    @ObservedObject var viewModel: ProcessTutorialViewModel
    let size: CGFloat
    @Environment(\.locale) private var locale

    private var etchProgress: CGFloat {
        min(CGFloat(viewModel.etchPoints.count) / 70.0, 1.0)
    }

    var body: some View {
        let waferRect = CGRect(x: 0, y: 0, width: size, height: size)
        let shouldShowWaferCircle = !(viewModel.phase == .packaging && viewModel.currentStep.rawValue >= ProcessStep.dieAttach.rawValue)
        let shouldShowPackagingFilm = viewModel.phase == .packaging && viewModel.currentStep.rawValue < ProcessStep.dieAttach.rawValue

        let base = AnyView(
            ZStack {
                if shouldShowWaferCircle {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.82, green: 0.87, blue: 0.92),
                                    Color(red: 0.58, green: 0.66, blue: 0.75)
                                ],
                                center: .center,
                                startRadius: size * 0.1,
                                endRadius: size * 0.52
                            )
                        )
                        .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 2))
                        .shadow(color: .black.opacity(0.2), radius: 22, x: 0, y: 10)
                        .frame(width: size, height: size)
                }

                if viewModel.phase == .wafer {
                    circuitLayer
                    depositionLayer
                    etchedLayer
                    ionHitsLayer
                    diffusionLayer
                    polishingLayer
                    dustLayer
                    cleanPointsLayer
                    sprayLayer
                    lithographyLightLayer
                    heatEdgeLayer
                    cmpCoatingLayer
                } else {
                    // In packaging, keep wafer only for CP/Dicing; hide from die-attach onward.
                    if viewModel.currentStep.rawValue < ProcessStep.dieAttach.rawValue {
                        circuitLayer
                        cmpCoatingLayer
                        waferCutoutLayer
                    }
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        )

        return StepGestureStrategyFactory.make(for: viewModel.currentStep)
            .apply(to: base, in: waferRect, viewModel: viewModel)
            .allowsHitTesting(viewModel.stepInteractionEnabled)
            .overlay {
                if shouldShowPackagingFilm {
                    packagingProtectiveFilmLayer
                }
            }
            .overlay {
                if viewModel.phase == .packaging {
                    packagingLayer
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                lithographyProgressRing
            }
            .overlay(alignment: .topTrailing) {
                if viewModel.currentStep == .diffusion {
                    thermometerView
                        .offset(x: -size * 0.04, y: -size * 0.08)
                }
            }
    }

    private var circuitLayer: some View {
        let whiteBaseOpacity = viewModel.finalCircuitVisible ? 0.9 : viewModel.lithographyPatternOpacity
        let whiteEnhancedOpacity: Double = {
            if viewModel.currentStep.rawValue >= ProcessStep.etching.rawValue {
                return max(whiteBaseOpacity, 0.78 + Double(etchProgress) * 0.22)
            }
            return whiteBaseOpacity
        }()
        // Round 2 pattern should reveal only after lithography long-press completes (same as round 1).
        let blackBaseOpacity = viewModel.lithographyPatternOpacity
        let blackEnhancedOpacity: Double = {
            if viewModel.currentStep.rawValue >= ProcessStep.etching.rawValue {
                return max(blackBaseOpacity, 0.78 + Double(etchProgress) * 0.22)
            }
            return blackBaseOpacity
        }()

        return ZStack {
            // Round 1 pattern (white) stays visible.
            circuitPatternGroup(
                traces: viewModel.circuitTracesWhite,
                cells: viewModel.circuitCellsWhite,
                traceColor: Color.white.opacity(0.72),
                cellColor: Color.white.opacity(0.68)
            )
            .opacity(whiteEnhancedOpacity)

            // Round 2 lithography pattern (black) overlays as a new generated layer.
            circuitPatternGroup(
                traces: viewModel.circuitTracesBlack,
                cells: viewModel.circuitCellsBlack,
                traceColor: Color.black.opacity(0.78),
                cellColor: Color.black.opacity(0.74)
            )
            .opacity(blackEnhancedOpacity)
        }
        .blur(radius: viewModel.currentStep.rawValue >= ProcessStep.etching.rawValue ? 0 : 0.2)
        .shadow(color: Color.white.opacity(viewModel.currentStep.rawValue >= ProcessStep.etching.rawValue ? 0.22 : 0), radius: 2)
        .clipShape(Circle())
    }

    private var depositionLayer: some View {
        Group {
            if viewModel.completedSteps.contains(.etching) {
                EmptyView()
            } else
            if viewModel.currentStep.rawValue < ProcessStep.etching.rawValue {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.yellow.opacity(0.18), Color.orange.opacity(0.35)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size, height: size * viewModel.depositionProgress)
                    .offset(y: size * 0.5 - (size * viewModel.depositionProgress * 0.5))
                    .clipShape(Circle())
            } else {
                Canvas { ctx, canvasSize in
                    let area = CGRect(origin: .zero, size: canvasSize)
                    ctx.fill(
                        Path(ellipseIn: area),
                        with: .linearGradient(
                            Gradient(colors: [Color.yellow.opacity(0.18), Color.orange.opacity(0.35)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: canvasSize.width, y: canvasSize.height)
                        )
                    )

                    // Etching removes parts of the film along drag traces.
                    ctx.blendMode = .destinationOut
                    for point in viewModel.etchPoints {
                        let actual = CGPoint(x: point.x * canvasSize.width, y: point.y * canvasSize.height)
                        let cut = CGRect(x: actual.x - 34, y: actual.y - 34, width: 68, height: 68)
                        ctx.fill(Path(ellipseIn: cut), with: .color(.black))
                    }
                }
                .mask(Circle())
                .opacity(Double(viewModel.depositionProgress))
            }
        }
    }

    private var etchedLayer: some View {
        EmptyView()
    }

    private var ionHitsLayer: some View {
        let fadeByDiffusion: Double = {
            if viewModel.currentStep.rawValue >= ProcessStep.diffusion.rawValue {
                return max(0, 1 - viewModel.diffusionProgress)
            }
            return 1
        }()

        return ZStack {
            if viewModel.currentStep == .ionImplantation {
                ForEach(viewModel.ionTargets.filter { !$0.hit }) { target in
                    let x = target.point.x * size
                    let y = target.point.y * size
                    Circle()
                        .stroke(Color.cyan.opacity(0.9), lineWidth: 1.6)
                        .frame(width: 18, height: 18)
                        .position(x: x, y: y)
                }
            }

            ForEach(viewModel.implantHits) { hit in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [hit.color.opacity(0.95), hit.color.opacity(0.2)],
                            center: .center,
                            startRadius: 2,
                            endRadius: 16
                        )
                    )
                    .frame(width: 22, height: 22)
                    .position(x: hit.point.x * size, y: hit.point.y * size)
                    .blur(radius: 0.5)
                    .opacity(viewModel.currentStep == .diffusion ? 0 : fadeByDiffusion)
            }

            ForEach(viewModel.ionMissTaps) { miss in
                Circle()
                    .stroke(Color.red.opacity(0.9), lineWidth: 2)
                    .frame(width: 16, height: 16)
                    .position(x: miss.point.x * size, y: miss.point.y * size)
            }
        }
    }

    private var diffusionLayer: some View {
        ForEach(viewModel.implantHits) { hit in
            let progress = CGFloat(viewModel.diffusionProgress)
            let dx = (hit.point.x - 0.5) * (viewModel.diffusionAmount * 0.2 + progress * 0.3)
            let dy = (hit.point.y - 0.5) * (viewModel.diffusionAmount * 0.2 + progress * 0.3)
            let pointOpacity = max(0, 0.65 * (1 - progress))
            Circle()
                .fill(hit.color.opacity(Double(pointOpacity)))
                .frame(
                    width: 22 + viewModel.diffusionAmount * 16 + progress * 34,
                    height: 22 + viewModel.diffusionAmount * 16 + progress * 34
                )
                .position(x: (hit.point.x + dx) * size, y: (hit.point.y + dy) * size)
                .blur(radius: 2 + viewModel.diffusionAmount * 3 + progress * 3)
        }
    }

    private var polishingLayer: some View {
        ZStack {
            if viewModel.currentStep == .cmp || viewModel.completedSteps.contains(.cmp) {
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 90, height: 90)
                    .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 2))
                    .position(x: viewModel.polishingHead.x * size, y: viewModel.polishingHead.y * size)
                    .rotationEffect(.degrees(viewModel.polishingAngle))
            }
        }
    }

    private var cmpCoatingLayer: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [Color.white.opacity(0.22), Color.cyan.opacity(0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1.2))
            .opacity(viewModel.cmpCoatingVisible ? 1 : 0)
            .animation(.easeInOut(duration: 0.35), value: viewModel.cmpCoatingVisible)
    }

    @ViewBuilder
    private var lithographyProgressRing: some View {
        if viewModel.currentStep == .lithography && !viewModel.completedSteps.contains(.lithography) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.22), lineWidth: 5)
                    .frame(width: size + 16, height: size + 16)
                Circle()
                    .trim(from: 0, to: max(0, min(viewModel.lithographyHoldProgress, 1)))
                    .stroke(
                        Color(red: 0.23, green: 0.13, blue: 0.55).opacity(0.45),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: size + 16, height: size + 16)
            }
            .allowsHitTesting(false)
        }
    }

    private var dustLayer: some View {
        ForEach(viewModel.cleanPoints) { cleanPoint in
            Circle()
                .fill(Color.gray.opacity(0.65))
                .frame(width: 9, height: 9)
                .position(x: cleanPoint.point.x * size, y: cleanPoint.point.y * size)
        }
        .opacity(viewModel.cleanModeEnabled ? 0 : viewModel.dustOpacity)
    }

    private var cleanPointsLayer: some View {
        ForEach(viewModel.cleanPoints) { point in
            let progress = min(point.dwell / 1.0, 1)
            let fadeOpacity = point.cleaned ? 0.0 : (1.0 - progress)
            Circle()
                .fill(
                    Color(
                        red: 0.55 - (0.25 * progress),
                        green: 0.55 + (0.25 * progress),
                        blue: 0.55 + (0.35 * progress)
                    )
                )
                .frame(width: 9, height: 9)
                .position(x: point.point.x * size, y: point.point.y * size)
                .opacity(fadeOpacity)
                .overlay {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.8), lineWidth: 1)
                            .frame(width: 11, height: 11)
                            .opacity(fadeOpacity)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 14, height: 14)
                            .rotationEffect(.degrees(-90))
                            .opacity(fadeOpacity)
                    }
                }
        }
        .opacity(viewModel.currentStep == .wetClean && viewModel.cleanModeEnabled ? 1 : 0)
    }

    private var sprayLayer: some View {
        ZStack {
            if viewModel.sprayActive || (viewModel.currentStep == .wetClean && viewModel.cleanModeEnabled) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.gray.opacity(0.7))
                    .frame(width: 22, height: 48)
                    .overlay(
                        Circle()
                            .fill(Color.blue.opacity(0.22))
                            .frame(width: 180, height: 80)
                            .blur(radius: 8)
                            .offset(y: -42)
                    )
                    .offset(
                        x: (viewModel.sprayPosition.x - 0.5) * size,
                        y: (viewModel.sprayPosition.y - 0.5) * size
                    )
            }
        }
        .frame(width: size, height: size)
    }

    private var lithographyLightLayer: some View {
        let uvColor = Color(red: 59.0 / 255.0, green: 32.0 / 255.0, blue: 141.0 / 255.0)
        return ZStack {
            if viewModel.currentStep == .lithography && viewModel.lithographyLightVisible {
                Text(L10n.string("wafer.euv_light", locale: locale))
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(uvColor.opacity(0.78), in: Capsule())
                    .foregroundStyle(.white)
                    .offset(y: -size * 0.6)
            }
            Circle()
                .fill(uvColor.opacity(viewModel.lithographyPressing ? 0.42 : viewModel.lithographyGlow * 0.2))
                .frame(width: size * 1.05, height: size * 1.05)
                .blur(radius: 20)
        }
    }

    private var heatEdgeLayer: some View {
        Circle()
            .stroke(Color.red.opacity(viewModel.edgeHeat * 0.8), lineWidth: 16)
            .frame(width: size + 12, height: size + 12)
            .blur(radius: 3)
    }

    private var thermometerView: some View {
        let targetRange = TutorialTiming.diffusionTargetRangeCelsius
        let minC = targetRange.lowerBound
        let maxC = targetRange.upperBound
        enum ThermalState {
            case below
            case inRange
            case above
        }

        let state: ThermalState = {
            if viewModel.currentTemperature < minC { return .below }
            if viewModel.currentTemperature > maxC { return .above }
            return .inRange
        }()
        let tone: Color = {
            switch state {
            case .below: return .blue
            case .inRange: return .green
            case .above: return .red
            }
        }()
        let usesCelsius = AppLanguage.language(for: locale.identifier) != .english
        let displayTemperature = usesCelsius
            ? viewModel.currentTemperature
            : Int((Double(viewModel.currentTemperature) * 9.0 / 5.0).rounded() + 32.0)
        let displayMinimum = usesCelsius
            ? minC
            : Int((Double(minC) * 9.0 / 5.0).rounded() + 32.0)
        let displayMaximum = usesCelsius
            ? maxC
            : Int((Double(maxC) * 9.0 / 5.0).rounded() + 32.0)

        return VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "thermometer.medium")
                .font(.caption.weight(.semibold))
                .foregroundStyle(tone)
            Text(
                String(
                    format: L10n.string("thermometer.value_format", locale: locale),
                    locale: locale,
                    displayTemperature
                )
            )
                .font(.system(.title3, design: .monospaced).weight(.bold))
                .foregroundStyle(tone)
            Text(
                String(
                    format: L10n.string("thermometer.target_format", locale: locale),
                    locale: locale,
                    displayMinimum,
                    displayMaximum
                )
            )
                .font(.caption2)
                .foregroundStyle(tone.opacity(0.9))
            Text(
                String(
                    format: L10n.string("progress.percent_format", locale: locale),
                    locale: locale,
                    Int(viewModel.diffusionProgress * 100)
                )
            )
                .font(.caption2)
                .foregroundStyle(.secondary)
            ProgressView(value: viewModel.diffusionProgress, total: 1)
                .tint(tone)
        }
        .padding(10)
        .frame(width: 130)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(tone.opacity(0.55), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var packagingLayer: some View {
        switch viewModel.currentStep {
        case .cpTest:
            cpTestLayer
        case .dicing:
            dicingLayer
        case .dieAttach:
            dieAttachLayer
        case .wireBond:
            wireBondLayer
        case .molding:
            moldingLayer
        case .finalTest:
            finalTestLayer
        default:
            EmptyView()
        }
    }

    private var cpTestLayer: some View {
        let resultTone: Color = {
            if let pass = viewModel.cpResultPass {
                return pass ? .green : .red
            }
            return .cyan
        }()

        return ZStack {
            ForEach(viewModel.cpProbePoints) { probe in
                Circle()
                    .stroke(
                        probe.tested
                            ? (probe.pass ? Color.green.opacity(0.9) : Color.red.opacity(0.9))
                            : Color.cyan.opacity(0.9),
                        lineWidth: 2
                    )
                    .background(
                        Circle().fill(
                            probe.tested
                                ? (probe.pass ? Color.green.opacity(0.28) : Color.red.opacity(0.28))
                                : Color.clear
                        )
                    )
                    .frame(width: 18, height: 18)
                    .position(x: probe.point.x * size, y: probe.point.y * size)
            }

            if let contact = viewModel.cpProbeContact {
                Rectangle()
                    .fill(Color.gray.opacity(0.8))
                    .frame(width: 3, height: 74)
                    .position(x: contact.x * size, y: (contact.y * size) - 32)
            }

            if let pass = viewModel.cpResultPass {
                VStack(spacing: 4) {
                    Text(L10n.string(pass ? "result.pass" : "result.fail", locale: locale))
                        .font(.caption.bold())
                        .foregroundStyle(resultTone)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(resultTone.opacity(0.2))
                        .frame(width: 70, height: 18)
                        .overlay {
                            Capsule()
                                .fill(resultTone)
                                .frame(width: 24 + (viewModel.cpWaveProgress * 42), height: 4)
                        }
                }
                .offset(y: -size * 0.43)
            }
        }
    }

    private var dicingLayer: some View {
        ZStack {
            ForEach(viewModel.dicingLines) { line in
                Path { path in
                    path.move(to: CGPoint(x: line.start.x * size, y: line.start.y * size))
                    path.addLine(to: CGPoint(x: line.end.x * size, y: line.end.y * size))
                }
                .stroke(
                    line.completed ? Color.green.opacity(0.85) : Color.white.opacity(0.65),
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [7, 6])
                )
            }

            ForEach(Array(viewModel.dicingStrokeSegments.enumerated()), id: \.offset) { _, segment in
                Path { path in
                    guard let first = segment.first else { return }
                    path.move(to: CGPoint(x: first.x * size, y: first.y * size))
                    for point in segment.dropFirst() {
                        path.addLine(to: CGPoint(x: point.x * size, y: point.y * size))
                    }
                }
                .stroke(Color.orange.opacity(0.85), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
            }

            if viewModel.dicedMode {
                dicedRectPiece
            }
        }
    }

    private var dicedRectPiece: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        let cutoutWidth = size * cutout.width
        let cutoutHeight = size * cutout.height
        let storage = viewModel.dicingPieceStoragePointNormalized

        return ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.66, green: 0.73, blue: 0.8), Color(red: 0.48, green: 0.56, blue: 0.65)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: cutoutWidth, height: cutoutHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.white.opacity(0.52), lineWidth: 1)
                )
                .position(x: storage.x * size, y: storage.y * size)

            RoundedRectangle(cornerRadius: 5)
                .stroke(Color.white.opacity(0.45), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                .frame(width: cutoutWidth, height: cutoutHeight)
                .position(x: cutout.midX * size, y: cutout.midY * size)
        }
    }

    private var basePackagingBoard: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        let boardScaleX: CGFloat = 1.3
        let boardScaleY: CGFloat = 1.28
        return ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(Color.black.opacity(0.28))
                .frame(width: size * cutout.width * boardScaleX, height: size * cutout.height * boardScaleY)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(Color.white.opacity(0.32), lineWidth: 1.4)
                )
        }
    }

    private var dieAttachLayer: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        let target = viewModel.dieAttachTargetPointNormalized
        return ZStack {
            basePackagingBoard
            if !viewModel.bondDiePlaced {
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                    .frame(width: size * cutout.width, height: size * cutout.height)
                    .position(x: target.x * size, y: target.y * size)
            }
            dieBody
        }
    }

    private var wireBondLayer: some View {
        let p = CGFloat(viewModel.wireBondIntroProgress)
        let zoom = 0.95 + (1.35 * p)
        return ZStack {
            basePackagingBoard
                .scaleEffect(zoom)
                .opacity(0.5 + (0.5 * p))

            dieBody
                .scaleEffect(zoom)
                .opacity(0.5 + (0.5 * p))

            ForEach(viewModel.bondPads.filter { !$0.connected }) { pad in
                Circle()
                    .fill(Color.orange.opacity(0.7))
                    .frame(width: 9, height: 9)
                    .position(x: pad.point.x * size, y: pad.point.y * size)
            }

            ForEach(viewModel.bondWires) { wire in
                Path { path in
                    path.move(to: CGPoint(x: wire.from.x * size, y: wire.from.y * size))
                    path.addLine(to: CGPoint(x: wire.to.x * size, y: wire.to.y * size))
                }
                .stroke(Color.black.opacity(0.9), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
    }

    private var dieBody: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        return RoundedRectangle(cornerRadius: 5)
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.66, green: 0.73, blue: 0.8), Color(red: 0.48, green: 0.56, blue: 0.65)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size * cutout.width, height: size * cutout.height)
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.white.opacity(0.52), lineWidth: 1)
            )
            .position(x: viewModel.bondDiePosition.x * size, y: viewModel.bondDiePosition.y * size)
    }

    @ViewBuilder
    private var waferCutoutLayer: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        let showCutout = viewModel.phase == .packaging
            && (viewModel.currentStep.rawValue > ProcessStep.dicing.rawValue || viewModel.dicedMode)
        if showCutout {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color.black.opacity(0.5))
                .frame(width: size * cutout.width, height: size * cutout.height)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)
                )
                .position(x: cutout.midX * size, y: cutout.midY * size)
        }
    }

    private var moldingLayer: some View {
        let cutout = viewModel.dicingCutoutRectNormalized
        let zoom = 0.95 + (1.35 * CGFloat(viewModel.wireBondIntroProgress))
        let moldingWidth = size * cutout.width * zoom
        let moldingHeight = size * cutout.height * zoom
        let shouldAnimateChipText = viewModel.currentStep == .molding && !viewModel.moldingTextAnimationCompleted
        return ZStack {
            wireBondLayer
            if viewModel.moldingApplied {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.black.opacity(0.82))
                    .frame(width: moldingWidth, height: moldingHeight)
                    .overlay(
                        ZStack {
                            if !viewModel.chipCustomName.isEmpty {
                                // Left-top: event label
                                VStack(alignment: .leading, spacing: 2) {
                                    chipMarkingText(
                                        "Swift Student Challenge",
                                        size: size * 0.022,
                                        weight: .semibold,
                                        animate: shouldAnimateChipText,
                                        delay: TutorialTiming.moldingTitleDelay,
                                        charInterval: TutorialTiming.moldingTitleCharInterval
                                    )
                                    chipMarkingText(
                                        "26",
                                        size: size * 0.025,
                                        weight: .bold,
                                        animate: shouldAnimateChipText,
                                        delay: TutorialTiming.moldingEditionDelay,
                                        charInterval: TutorialTiming.moldingEditionCharInterval
                                    )
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                .padding(.top, 8)
                                .padding(.leading, 8)

                                // Center: chip custom name
                                chipMarkingText(
                                    viewModel.chipCustomName,
                                    size: size * 0.04,
                                    weight: .bold,
                                    animate: shouldAnimateChipText,
                                    delay: TutorialTiming.moldingNameDelay,
                                    charInterval: TutorialTiming.moldingNameCharInterval,
                                    uppercase: true,
                                    lineLimit: 1,
                                    minimumScaleFactor: 0.6
                                )

                                // Right-bottom: date
                                chipMarkingText(
                                    currentDateText,
                                    size: size * 0.02,
                                    weight: .medium,
                                    animate: shouldAnimateChipText,
                                    delay: TutorialTiming.moldingDateDelay,
                                    charInterval: TutorialTiming.moldingDateCharInterval,
                                    onFinished: {
                                        viewModel.moldingTextAnimationDidFinish()
                                    }
                                )
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                .padding(.trailing, 8)
                                .padding(.bottom, 7)
                            }
                        }
                        .foregroundStyle(Color.white.opacity(0.92))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .position(x: viewModel.bondDiePosition.x * size, y: viewModel.bondDiePosition.y * size)
            }
        }
    }

    @ViewBuilder
    private func chipMarkingText(
        _ text: String,
        size: CGFloat,
        weight: Font.Weight,
        animate: Bool,
        delay: TimeInterval,
        charInterval: TimeInterval,
        uppercase: Bool = false,
        lineLimit: Int? = nil,
        minimumScaleFactor: CGFloat? = nil,
        onFinished: (() -> Void)? = nil
    ) -> some View {
        if animate {
            TypewriterText(
                text,
                delay: delay,
                charInterval: charInterval,
                font: .custom("Orbitron", size: size),
                weight: weight,
                uppercase: uppercase,
                lineLimit: lineLimit,
                minimumScaleFactor: minimumScaleFactor,
                onCharacterReveal: {
                    SoundPlayer.shared.triggerTypingHaptic()
                },
                onFinished: onFinished
            )
        } else {
            Text(uppercase ? text.uppercased() : text)
                .font(.custom("Orbitron", size: size))
                .fontWeight(weight)
                .lineLimit(lineLimit)
                .minimumScaleFactor(minimumScaleFactor ?? 1.0)
        }
    }

    private var currentDateText: String {
        Date.now.formatted(
            Date.FormatStyle(date: .numeric, time: .omitted)
                .locale(locale)
        )
    }

    private var finalTestLayer: some View {
        ZStack {
            moldingLayer
            if !viewModel.tutorialCompleted && !viewModel.finalTestQualified {
                ForEach(viewModel.finalTestTargets) { target in
                    let x = target.point.x * size
                    let y = target.point.y * size
                    ZStack {
                        Circle()
                            .stroke(target.completed ? Color.green.opacity(0.95) : Color.orange.opacity(0.95), lineWidth: 2.2)
                            .frame(width: 22, height: 22)
                        Circle()
                            .trim(from: 0, to: target.holdProgress)
                            .stroke(
                                target.completed ? Color.green : Color.orange,
                                style: StrokeStyle(lineWidth: 3, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 28, height: 28)
                    }
                    .position(x: x, y: y)
                }
            } else if !viewModel.tutorialCompleted {
                Text(L10n.string("result.pass_uppercase", locale: locale))
                    .font(.custom("Orbitron", size: size * 0.14))
                    .fontWeight(.black)
                    .foregroundStyle(Color.green.opacity(0.95))
                    .shadow(color: Color.green.opacity(0.45), radius: 10)
            }

            if !viewModel.tutorialCompleted {
                HStack(spacing: 6) {
                    ProgressView(value: viewModel.finalTestOverallProgress, total: 1)
                        .tint(viewModel.finalTestQualified ? .green : .orange)
                        .frame(width: 120)
                    Text(
                        viewModel.finalTestOverallProgress.formatted(
                            .percent.precision(.fractionLength(0)).locale(locale)
                        )
                    )
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(viewModel.finalTestQualified ? .green : .orange)
                }
                .padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .offset(y: -size * 0.55)
            }
        }
    }

    private var packagingProtectiveFilmLayer: some View {
        return Circle()
            .fill(Color.black.opacity(0.3))
            .overlay(Circle().stroke(Color.black.opacity(0.45), lineWidth: 1.2))
            .opacity(viewModel.phase == .packaging ? 1 : 0)
            .animation(.easeInOut(duration: 0.25), value: viewModel.phase)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func circuitPatternGroup(
        traces: [CircuitTrace],
        cells: [CGRect],
        traceColor: Color,
        cellColor: Color
    ) -> some View {
        ZStack {
            ForEach(traces) { trace in
                Path { path in
                    guard let first = trace.points.first else { return }
                    path.move(to: CGPoint(x: first.x * size, y: first.y * size))
                    for point in trace.points.dropFirst() {
                        path.addLine(to: CGPoint(x: point.x * size, y: point.y * size))
                    }
                }
                .stroke(traceColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }

            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                Rectangle()
                    .stroke(cellColor, lineWidth: 1.6)
                    .frame(width: cell.width * size, height: cell.height * size)
                    .position(x: cell.midX * size, y: cell.midY * size)
            }
        }
    }
}
