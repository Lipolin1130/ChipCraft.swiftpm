import SwiftUI

struct TypewriterText: View {
    let text: String
    let delay: Double
    let charInterval: Double
    let font: Font
    let weight: Font.Weight
    let uppercase: Bool
    let lineLimit: Int?
    let minimumScaleFactor: CGFloat?
    let onCharacterReveal: (() -> Void)?
    let onFinished: (() -> Void)?

    @State private var animationStart = Date()
    @State private var didNotifyFinish = false
    @State private var lastRenderedCount = 0

    init(
        _ text: String,
        delay: Double = 0,
        charInterval: Double = 0.05,
        font: Font,
        weight: Font.Weight = .regular,
        uppercase: Bool = false,
        lineLimit: Int? = nil,
        minimumScaleFactor: CGFloat? = nil,
        onCharacterReveal: (() -> Void)? = nil,
        onFinished: (() -> Void)? = nil
    ) {
        self.text = text
        self.delay = delay
        self.charInterval = max(charInterval, 0.01)
        self.font = font
        self.weight = weight
        self.uppercase = uppercase
        self.lineLimit = lineLimit
        self.minimumScaleFactor = minimumScaleFactor
        self.onCharacterReveal = onCharacterReveal
        self.onFinished = onFinished
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let resolved = uppercase ? text.uppercased() : text
            let elapsed = context.date.timeIntervalSince(animationStart) - delay
            let count: Int = {
                guard elapsed > 0 else { return 0 }
                let revealed = Int(elapsed / charInterval) + 1
                return min(revealed, resolved.count)
            }()

            let rendered = String(resolved.prefix(max(0, count)))
            let finishedNow = resolved.isEmpty || count >= resolved.count

            Text(rendered)
                .font(font)
                .fontWeight(weight)
                .lineLimit(lineLimit)
                .minimumScaleFactor(minimumScaleFactor ?? 1.0)
                .onChange(of: count) { newCount in
                    guard newCount > lastRenderedCount else {
                        lastRenderedCount = newCount
                        return
                    }
                    let delta = newCount - lastRenderedCount
                    for _ in 0..<delta {
                        onCharacterReveal?()
                    }
                    lastRenderedCount = newCount
                }
                .onChange(of: finishedNow) { done in
                    guard done else { return }
                    guard !didNotifyFinish else { return }
                    didNotifyFinish = true
                    onFinished?()
                }
        }
        .onAppear {
            animationStart = Date()
            didNotifyFinish = false
            lastRenderedCount = 0
        }
        .onChange(of: text) { _ in
            animationStart = Date()
            didNotifyFinish = false
            lastRenderedCount = 0
        }
    }
}
