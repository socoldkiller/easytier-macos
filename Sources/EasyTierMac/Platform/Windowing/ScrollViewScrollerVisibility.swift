import AppKit
import SwiftUI

extension View {
    func sidebarScrollIndicators() -> some View {
        scrollIndicators(.automatic, axes: .vertical)
            .hideScrollViewScrollers(vertical: false)
    }

    func hideScrollViewScrollers(vertical: Bool = true, horizontal: Bool = true) -> some View {
        let axes = hiddenScrollIndicatorAxes(vertical: vertical, horizontal: horizontal)
        return scrollIndicators(.hidden, axes: axes)
            .background(ScrollViewScrollerHider(axes: axes))
    }
}

private func hiddenScrollIndicatorAxes(vertical: Bool, horizontal: Bool) -> Axis.Set {
    var axes: Axis.Set = []
    if vertical { axes.insert(.vertical) }
    if horizontal { axes.insert(.horizontal) }
    return axes
}

private struct ScrollViewScrollerHider: NSViewRepresentable {
    var axes: Axis.Set

    func makeNSView(context _: Context) -> ScrollerHidingView {
        ScrollerHidingView(axes: axes)
    }

    func updateNSView(_ nsView: ScrollerHidingView, context _: Context) {
        nsView.axes = axes
        nsView.scheduleApply()
    }
}

private final class ScrollerHidingView: NSView {
    var axes: Axis.Set {
        didSet { scheduleApply() }
    }

    private var applyIsScheduled = false

    init(axes: Axis.Set) {
        self.axes = axes
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        scheduleApply()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleApply()
    }

    override func layout() {
        super.layout()
        scheduleApply()
    }

    func scheduleApply() {
        guard !applyIsScheduled else { return }
        applyIsScheduled = true

        Task { @MainActor [weak self] in
            await Task.yield()
            guard let self else { return }
            self.applyIsScheduled = false
            self.hideScrollers()
        }
    }

    private func hideScrollers() {
        guard let root = window?.contentView ?? hierarchyRoot else { return }
        root.hideScrollers(axes: axes)
    }

    private var hierarchyRoot: NSView? {
        var view: NSView? = self
        while let superview = view?.superview {
            view = superview
        }
        return view
    }
}

private extension NSView {
    func hideScrollers(axes: Axis.Set) {
        if let scrollView = self as? NSScrollView {
            scrollView.applyScrollerVisibility(hiding: axes)
        }

        for subview in subviews {
            subview.hideScrollers(axes: axes)
        }
    }
}

final class SidebarScroller: NSScroller {
    override class var isCompatibleWithOverlayScrollers: Bool { true }

    // Keep the native knob geometry for dragging and page clicks.
    var visibleKnobRect: NSRect {
        let knob = rect(for: .knob)
        let width: CGFloat = scrollerStyle == .overlay ? 3 : 4
        return knob.insetBy(dx: max(0, (knob.width - width) / 2), dy: 0)
    }

    override func drawKnob() {
        let rect = visibleKnobRect
        guard !rect.isEmpty else { return }
        let radius = rect.width / 2
        let color = isHighlighted ? NSColor.secondaryLabelColor : .tertiaryLabelColor
        color.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
    }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {}
}

extension NSScrollView {
    func applyScrollerVisibility(hiding axes: Axis.Set) {
        autohidesScrollers = true

        // Window-wide passes also reach the sidebar. Let AppKit manage its vertical indicator.
        if (documentView as? NSTableView)?.effectiveStyle == .sourceList {
            if let scroller = verticalScroller, !(scroller is SidebarScroller) {
                let sidebarScroller = SidebarScroller(frame: scroller.frame)
                sidebarScroller.controlSize = .small
                verticalScroller = sidebarScroller
                reflectScrolledClipView(contentView)
            }
        } else if axes.contains(.vertical) {
            hasVerticalScroller = false
            verticalScroller?.isHidden = true
        }

        if axes.contains(.horizontal) {
            hasHorizontalScroller = false
            horizontalScroller?.isHidden = true
        }
    }
}
