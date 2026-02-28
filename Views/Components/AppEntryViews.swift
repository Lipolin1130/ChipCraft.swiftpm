import SwiftUI

enum StageIntro: Equatable {
    case manufacturing
    case packaging

    var title: String {
        switch self {
        case .manufacturing:
            return "Manufacturing"
        case .packaging:
            return "Packaging & Testing"
        }
    }

    var subtitle: String {
        switch self {
        case .manufacturing:
            return "Translating the digital blueprint into physical circuitry."
        case .packaging:
            return "Providing structural integrity and verifying functional reliability."
        }
    }

    var icon: String {
        switch self {
        case .manufacturing:
            return "cpu"
        case .packaging:
            return "shippingbox"
        }
    }

    var accent: Color {
        switch self {
        case .manufacturing:
            return Color(red: 0.38, green: 0.76, blue: 0.94)
        case .packaging:
            return Color(red: 0.95, green: 0.72, blue: 0.38)
        }
    }

    var tagline: String {
        switch self {
        case .manufacturing:
            return "Nano-Fabrication Phase"
        case .packaging:
            return "Reliability Validation Phase"
        }
    }

    var body: String {
        switch self {
        case .manufacturing:
            return "This is a process of \"nanometer-scale sculpting\" performed on a silicon wafer. Through thousands of cycles involving optical, chemical, and physical processes, we construct complex 3D structures composed of billions of microscopic switches-known as transistors-onto a once-flat silicon surface."
        case .packaging:
            return "While a fabricated wafer is functional, it is extremely fragile and cannot directly interface with electronic devices. The Packaging and Testing phase is responsible for dicing the wafer into individual dies, encasing them in protective housings with functional leads, and ensuring each chip operates flawlessly under rigorous environmental conditions before shipment."
        }
    }
}

struct HomeStartView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 36) {
            Spacer(minLength: 0)
            Text("ChipCraft")
                .font(.custom("Orbitron", size: 56))
                .fontWeight(.black)
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 6)

            Button("Start") {
                onStart()
            }
            .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
            .buttonStyle(.borderedProminent)
            .bold()

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct BlueprintIntroCardView: View {
    let onUnderstand: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer(minLength: 0)
            Text("System Ready: Design Blueprint Loaded")
                .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                .fontWeight(.bold)
                .foregroundStyle(.black)
                .shadow(color: .black.opacity(0.2), radius: 3)

            Text("The architectural design is complete. Billions of circuit paths have been mapped onto the digital layout. Now, entering the Nano-Fabrication Lab to bring this blueprint to life on a silicon wafer.")
                .font(.body)
                .foregroundStyle(.black)
                .lineSpacing(3)

            HStack {
                Spacer()
                Button("Understand") {
                    onUnderstand()
                }
                .buttonStyle(.borderedProminent)
                .bold()
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

struct StageIntroCardView: View {
    let stage: StageIntro
    let onUnderstand: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [stage.accent, stage.accent.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: 8)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: stage.icon)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(stage.accent)
                            .frame(width: 34, height: 34)
                            .background(stage.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(stage.title)
                                .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                                .fontWeight(.bold)
                                .foregroundStyle(.black)
                            Text(stage.subtitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.black)
                        }
                    }

                    Divider()
                        .overlay(Color.white.opacity(0.16))

                    Text(stage.body)
                        .font(.body)
                        .foregroundStyle(.black)
                        .lineSpacing(3)

                    HStack {

                        Spacer()

                        Button("Understand") {
                            onUnderstand()
                        }
                        .buttonStyle(.borderedProminent)
                        .bold()
                    }
                }
                .padding(18)
            }
            Spacer(minLength: 0)
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}
