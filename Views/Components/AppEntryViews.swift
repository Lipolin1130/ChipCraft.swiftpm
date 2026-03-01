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
            return "This is a process of \"nanometer-scale sculpting\" performed on a silicon wafer.\n\n Through thousands of cycles involving optical, chemical, and physical processes, we construct complex 3D structures composed of billions of microscopic switches-known as transistors-onto a once-flat silicon surface."
        case .packaging:
            return "While a fabricated wafer is functional, it is extremely fragile and cannot directly interface with electronic devices.\n\n The Packaging and Testing phase is responsible for dicing the wafer into individual dies, encasing them in protective housings with functional leads, and ensuring each chip operates flawlessly under rigorous environmental conditions before shipment."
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

            Text("The architectural design is complete.\n\n Billions of circuit paths have been mapped onto the digital layout.\n\n Now, entering the Lab to bring this blueprint to life on a silicon wafer.")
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

struct StepDeepDiveContent {
    let title: String
    let overview: String
    let technicalTitle1: String
    let technicalBody1: String
    let technicalTitle2: String
    let technicalBody2: String

    static func forStep(_ step: ProcessStep) -> StepDeepDiveContent {
        switch step {
        case .wetClean:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Chemical Precision",
                technicalBody1: "We use a mixture of ultrapure water (UPW) and specific chemicals like hydrogen peroxide (H2O2) and ammonium hydroxide (NH4OH) to neutralize surface contaminants.",
                technicalTitle2: "Surface Preparation",
                technicalBody2: "Beyond removing dust, this step prepares the surface energy of the silicon wafer, ensuring that the subsequent thin films or photoresists adhere perfectly to the substrate."
            )
        case .deposition:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Types of Deposition",
                technicalBody1: "We primarily use Physical Vapor Deposition (PVD) for metals and Chemical Vapor Deposition (CVD) for insulating layers.",
                technicalTitle2: "Atomic Precision",
                technicalBody2: "Modern advanced logic chips require Atomic Layer Deposition (ALD), which allows engineers to deposit materials one single layer of atoms at a time."
            )
        case .lithography:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "EUV: The Cutting Edge",
                technicalBody1: "Advanced chips use Extreme Ultraviolet (EUV) light, which has a wavelength of only 13.5 nm, allowing us to print patterns smaller than a single virus.",
                technicalTitle2: "The Master Blueprint",
                technicalBody2: "A photomask acts as a high-precision stencil, containing the circuit patterns that are projected onto the wafer with nanometer accuracy."
            )
        case .etching:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Dry Etching vs. Wet Etching",
                technicalBody1: "We primarily use \"Dry Etching\" (Plasma Etching), which uses high-energy gas ions to strike the surface vertically, ensuring precise, straight walls for nanometer-scale features.",
                technicalTitle2: "Selectivity",
                technicalBody2: "The etching chemicals are carefully tuned to remove only the target material while leaving the protective photoresist and underlying layers untouched."
            )
        case .ionImplantation:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "The Particle Accelerator",
                technicalBody1: "An ion implanter acts like a precise particle accelerator.\n\n It ionizes a source gas (like Boron or Phosphorus), accelerates the ions to incredible speeds, and beams them into specific areas of the wafer.",
                technicalTitle2: "Depth Control",
                technicalBody2: "By adjusting the acceleration voltage, engineers can control exactly how deep the ions penetrate the silicon, down to a few nanometers."
            )
        case .diffusion:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Thermal Activation",
                technicalBody1: "High temperatures (often over 1,000°C) give atoms enough energy to move from areas of high concentration to low concentration, a process known as \"Drive-in.\"",
                technicalTitle2: "Annealing",
                technicalBody2: "This step also \"heals\" the silicon.\n\n The intense heat allows the silicon atoms to rearrange themselves back into a perfect crystal lattice after being bombarded by ions."
            )
        case .cmp:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "The Dual Action",
                technicalBody1: "\"Chemical\" action uses acidic or basic slurry to soften the surface material, while \"Mechanical\" action uses a rotating polishing pad to buff it away.",
                technicalTitle2: "Planarization Precision",
                technicalBody2: "CMP can achieve global planarization with variations of less than a few nanometers across the entire 12-inch wafer."
            )
        case .cpTest:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Probe Card Precision",
                technicalBody1: "A specialized \"Probe Card\" with thousands of microscopic needles (probes) makes physical contact with the bonding pads on each die.",
                technicalTitle2: "Wafer Binning",
                technicalBody2: "Each die is categorized or \"binned\" based on its performance. Non-functional dies are marked in a digital \"Wafer Map\" so they can be discarded after dicing."
            )
        case .dicing:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Precision Cutting",
                technicalBody1: "To avoid cracking the fragile silicon, high-speed diamond saws or lasers are used while water cools the blade and washes away debris.",
                technicalTitle2: "Kerf Management",
                technicalBody2: "The spacing between dies, called the 'kerf,' is kept minimal to maximize the number of chips produced from a single wafer."
            )
        case .dieAttach:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Epoxy & Adhesive",
                technicalBody1: "A specialized silver-filled epoxy or non-conductive film is applied to ensure a strong thermal and mechanical bond between the die and substrate.",
                technicalTitle2: "High-Speed Alignment",
                technicalBody2: "Advanced vision systems align the chip with sub-micron accuracy in milliseconds, ensuring perfect placement for subsequent wiring."
            )
        case .wireBond:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Thermosonic Bonding",
                technicalBody1: "We use a process called Thermosonic Bonding, which combines heat, ultrasonic energy, and pressure to form a reliable weld between the wire and the bonding pad.",
                technicalTitle2: "Ultra-fine Metallurgy",
                technicalBody2: "The wires are typically made of Gold (Au) or Copper (Cu) and are as thin as 15 to 25 micrometers—significantly thinner than a human hair."
            )
        case .molding:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Transfer Molding",
                technicalBody1: "We use a process called Transfer Molding, where solid epoxy pellets are melted and injected into a mold cavity at high pressure, perfectly filling the gaps around the die without breaking the microscopic gold wires.",
                technicalTitle2: "Laser Marking",
                technicalBody2: "A high-precision laser beam is used to ablate the surface of the black resin, engraving essential information such as the manufacturer product model and batch code."
            )
        case .finalTest:
            return StepDeepDiveContent(
                title: step.title,
                overview: step.description,
                technicalTitle1: "Electrical Characterization",
                technicalBody1: "High-speed Automated Test Equipment (ATE) measures voltage, current, and signal timing across all pins to verify that the chip meets its performance specifications (e.g., clock speed).",
                technicalTitle2: "Burn-in & Stress Testing",
                technicalBody2: "Chips are subjected to \"Burn-in\" tests, where they are operated at elevated temperatures and voltages for hours to identify and weed out components that might fail early in their lifespan."
            )
        }
    }
}

struct StepDeepDiveCardView: View {
    let step: ProcessStep
    let onUnderstand: () -> Void

    private var accent: Color {
        switch step {
        case .wetClean, .deposition, .lithography, .etching, .ionImplantation, .diffusion, .cmp:
            return Color(red: 0.38, green: 0.76, blue: 0.94)
        default:
            return Color(red: 0.95, green: 0.72, blue: 0.38)
        }
    }

    var body: some View {
        let content = StepDeepDiveContent.forStep(step)

        VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [accent, accent.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: 8)

                VStack(alignment: .leading, spacing: 14) {
                    Text(content.title)
                        .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                        .fontWeight(.bold)
                        .foregroundStyle(.black)

                    Divider()
                        .overlay(Color.white.opacity(0.16))

                    ScrollView(showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Overview")
                                .font(.headline.weight(.bold))
                            Text(formattedForSentenceBreak(content.overview))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)

                            Divider()

                            Text(content.technicalTitle1)
                                .font(.subheadline.weight(.bold))
                            Text(formattedForSentenceBreak(content.technicalBody1))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)

                            Text(content.technicalTitle2)
                                .font(.subheadline.weight(.bold))
                            Text(formattedForSentenceBreak(content.technicalBody2))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)

                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 360)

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

    private func formattedForSentenceBreak(_ text: String) -> String {
        text
            .replacingOccurrences(of: ". ", with: ".\n")
            .replacingOccurrences(of: "! ", with: "!\n")
            .replacingOccurrences(of: "? ", with: "?\n")
    }
}
