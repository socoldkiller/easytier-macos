import AppKit
import SwiftUI

extension EnvironmentValues {
    @Entry var mainWindowFrostedBackdropEnabled = false
}

struct MainWindowBackdrop: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let prefersFrostedBackdrop: Bool

    func body(content: Content) -> some View {
        let isEnabled = prefersFrostedBackdrop && !reduceTransparency

        content
            .environment(\.mainWindowFrostedBackdropEnabled, isEnabled)
            .containerBackground(for: .window) {
                if isEnabled {
                    FrostedWindowBackdrop()
                } else {
                    Color(nsColor: .windowBackgroundColor)
                }
            }
    }
}

private struct FrostedWindowBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> FrostedWindowBackdropView {
        FrostedWindowBackdropView()
    }

    func updateNSView(_ nsView: FrostedWindowBackdropView, context: Context) {}

    static func dismantleNSView(_ nsView: FrostedWindowBackdropView, coordinator: ()) {
        nsView.restoreWindowBackground()
    }
}

@MainActor
final class FrostedWindowBackdropView: NSVisualEffectView {
    private weak var backdropWindow: NSWindow?
    private var originalBackground: (color: NSColor, isOpaque: Bool)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        material = .underWindowBackground
        blendingMode = .behindWindow
        state = .followsWindowActiveState
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window, backdropWindow !== window else { return }

        originalBackground = (window.backgroundColor, window.isOpaque)
        backdropWindow = window
        window.backgroundColor = .clear
        window.isOpaque = false
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow !== backdropWindow {
            restoreWindowBackground()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    func restoreWindowBackground() {
        if let window = backdropWindow, let originalBackground {
            window.backgroundColor = originalBackground.color
            window.isOpaque = originalBackground.isOpaque
        }
        backdropWindow = nil
        originalBackground = nil
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
