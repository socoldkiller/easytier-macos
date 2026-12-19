import AppKit
import SwiftUI
import Testing
@testable import EasyTierMac

@MainActor
@Test func windowScrollerPolicyKeepsOnlyTheSidebarIndicatorCompact() throws {
    let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 260, height: 400))
    let table = NSTableView()
    table.style = .sourceList
    scrollView.documentView = table
    scrollView.hasVerticalScroller = true
    scrollView.hasHorizontalScroller = true
    let originalStyle = scrollView.scrollerStyle

    scrollView.applyScrollerVisibility(hiding: .horizontal)
    let scroller = try #require(scrollView.verticalScroller as? SidebarScroller)
    scrollView.applyScrollerVisibility(hiding: [.vertical, .horizontal])

    #expect(scrollView.hasVerticalScroller)
    #expect(scrollView.verticalScroller === scroller)
    #expect(scroller.controlSize == .small)
    #expect(scrollView.scrollerStyle == originalStyle)
    #expect(!scrollView.hasHorizontalScroller)

    table.style = .fullWidth
    scrollView.applyScrollerVisibility(hiding: .vertical)
    #expect(!scrollView.hasVerticalScroller)
}

@MainActor
@Test(arguments: [NSScroller.Style.legacy, .overlay])
func sidebarKnobIsThinnerThanItsNativeDragArea(_ style: NSScroller.Style) {
    let scroller = SidebarScroller(frame: NSRect(x: 0, y: 0, width: 15, height: 400))
    scroller.scrollerStyle = style
    scroller.controlSize = .small
    scroller.isEnabled = true
    scroller.knobProportion = 0.25
    scroller.doubleValue = 0.5

    let native = scroller.rect(for: .knob)
    let visible = scroller.visibleKnobRect
    #expect(visible.width == (style == .overlay ? 3 : 4))
    #expect(visible.width < native.width)
    #expect(visible.midX == native.midX)
    #expect(visible.minY == native.minY)
    #expect(visible.height == native.height)
}
