import SwiftUI
import UIKit

struct MultiTouchCaptureView: UIViewRepresentable {
    let onTouchesChanged: ([CGPoint]) -> Void

    func makeUIView(context: Context) -> TouchCaptureUIView {
        let view = TouchCaptureUIView()
        view.onTouchesChanged = onTouchesChanged
        return view
    }

    func updateUIView(_ uiView: TouchCaptureUIView, context: Context) {
        uiView.onTouchesChanged = onTouchesChanged
    }
}

final class TouchCaptureUIView: UIView {
    var onTouchesChanged: (([CGPoint]) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        emitCurrentPoints(from: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesMoved(touches, with: event)
        emitCurrentPoints(from: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        emitCurrentPoints(from: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        onTouchesChanged?([])
    }

    private func emitCurrentPoints(from event: UIEvent?) {
        guard let allTouches = event?.allTouches else {
            onTouchesChanged?([])
            return
        }

        let active = allTouches
            .filter { $0.phase == .began || $0.phase == .moved || $0.phase == .stationary }
            .map { $0.location(in: self) }

        onTouchesChanged?(active)
    }
}

