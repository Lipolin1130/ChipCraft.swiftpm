import SwiftUI

enum StageIntro: Equatable {
    case manufacturing
    case packaging

    var localizationID: String {
        switch self {
        case .manufacturing: return "manufacturing"
        case .packaging: return "packaging"
        }
    }

    var titleKey: String { "stage.\(localizationID).title" }
    var subtitleKey: String { "stage.\(localizationID).subtitle" }
    var bodyKey: String { "stage.\(localizationID).body" }

    var icon: String {
        switch self {
        case .manufacturing: return "cpu"
        case .packaging: return "shippingbox"
        }
    }

    var accent: Color {
        switch self {
        case .manufacturing: return Color(red: 0.38, green: 0.76, blue: 0.94)
        case .packaging: return Color(red: 0.95, green: 0.72, blue: 0.38)
        }
    }
}

struct HomeStartView: View {
    @Binding var selectedLanguage: AppLanguage
    let onStart: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 30) {
            Spacer(minLength: 0)
            Text("ChipCraft")
                .font(.custom("Orbitron", size: 56))
                .fontWeight(.black)
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 6)

            Picker(
                L10n.string("language.picker.label", locale: locale),
                selection: $selectedLanguage
            ) {
                ForEach(AppLanguage.allCases) { language in
                    Text(language.displayName).tag(language)
                }
            }
            .pickerStyle(.menu)
            .tint(.white)
            .font(.headline)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(.black.opacity(0.18), in: Capsule())
            .accessibilityLabel(L10n.string("language.picker.accessibility_label", locale: locale))
            .accessibilityValue(selectedLanguage.displayName)

            Button(L10n.string("button.start", locale: locale)) {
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

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer(minLength: 0)
            Text(L10n.string("blueprint.title", locale: locale))
                .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                .fontWeight(.bold)
                .foregroundStyle(.black)
                .shadow(color: .black.opacity(0.2), radius: 3)

            Text(L10n.string("blueprint.body", locale: locale))
                .font(.body)
                .foregroundStyle(.black)
                .lineSpacing(3)

            HStack {
                Spacer()
                Button(L10n.string("button.understand", locale: locale)) {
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

    @Environment(\.locale) private var locale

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
                            Text(L10n.string(stage.titleKey, locale: locale))
                                .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                                .fontWeight(.bold)
                                .foregroundStyle(.black)
                            Text(L10n.string(stage.subtitleKey, locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.black)
                        }
                    }

                    Divider().overlay(Color.white.opacity(0.16))

                    Text(L10n.string(stage.bodyKey, locale: locale))
                        .font(.body)
                        .foregroundStyle(.black)
                        .lineSpacing(3)

                    HStack {
                        Spacer()
                        Button(L10n.string("button.understand", locale: locale)) {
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
    let titleKey: String
    let overviewKey: String
    let technicalTitle1Key: String
    let technicalBody1Key: String
    let technicalTitle2Key: String
    let technicalBody2Key: String

    static func forStep(_ step: ProcessStep) -> StepDeepDiveContent {
        let prefix = "deep_dive.\(step.localizationID)"
        return StepDeepDiveContent(
            titleKey: step.titleKey,
            overviewKey: step.descriptionKey,
            technicalTitle1Key: "\(prefix).technical_title_1",
            technicalBody1Key: "\(prefix).technical_body_1",
            technicalTitle2Key: "\(prefix).technical_title_2",
            technicalBody2Key: "\(prefix).technical_body_2"
        )
    }
}

struct StepDeepDiveCardView: View {
    let step: ProcessStep
    let onUnderstand: () -> Void

    @Environment(\.locale) private var locale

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
                    Text(L10n.string(content.titleKey, locale: locale))
                        .font(.custom("Orbitron", size: UIFont.preferredFont(forTextStyle: .title2).pointSize))
                        .fontWeight(.bold)
                        .foregroundStyle(.black)

                    Divider().overlay(Color.white.opacity(0.16))

                    ScrollView(showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(L10n.string("deep_dive.overview", locale: locale))
                                .font(.headline.weight(.bold))
                            Text(L10n.string(content.overviewKey, locale: locale))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)

                            Divider()

                            Text(L10n.string(content.technicalTitle1Key, locale: locale))
                                .font(.subheadline.weight(.bold))
                            Text(L10n.string(content.technicalBody1Key, locale: locale))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)

                            Text(L10n.string(content.technicalTitle2Key, locale: locale))
                                .font(.subheadline.weight(.bold))
                            Text(L10n.string(content.technicalBody2Key, locale: locale))
                                .font(.body)
                                .foregroundStyle(.black)
                                .lineSpacing(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 360)

                    HStack {
                        Spacer()
                        Button(L10n.string("button.understand", locale: locale)) {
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
