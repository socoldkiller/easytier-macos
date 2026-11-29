import AppKit
import Testing
@testable import EasyTierMac
@testable import EasyTierShared

@Test func windowPresentationActivityReflectsVisibilityAndInteraction() {
    #expect(WindowPresentationActivityResolver.evaluate(
        renderEligible: false,
        applicationActive: true,
        windowKey: true
    ) == .suspended)
    #expect(WindowPresentationActivityResolver.evaluate(
        renderEligible: true,
        applicationActive: false,
        windowKey: true
    ) == .visibleInactive)
    #expect(WindowPresentationActivityResolver.evaluate(
        renderEligible: true,
        applicationActive: true,
        windowKey: false
    ) == .visibleInactive)
    #expect(WindowPresentationActivityResolver.evaluate(
        renderEligible: true,
        applicationActive: true,
        windowKey: true
    ) == .interactive)
}

@MainActor
@Test func frostedBackdropRestoresTheOriginalWindowBackgroundWhenRemoved() throws {
    let window = NSWindow(
        contentRect: CGRect(x: 0, y: 0, width: 300, height: 200),
        styleMask: [.titled, .closable],
        backing: .buffered,
        defer: false
    )
    let content = try #require(window.contentView)
    let originalColor = window.backgroundColor
    let wasOpaque = window.isOpaque
    let originalStyle = window.styleMask
    let titlebarWasTransparent = window.titlebarAppearsTransparent

    let backdrop = FrostedWindowBackdropView()
    content.addSubview(backdrop)

    #expect(backdrop.blendingMode == .behindWindow)
    #expect(backdrop.material == .underWindowBackground)
    #expect(window.backgroundColor == .clear)
    #expect(!window.isOpaque)
    #expect(window.styleMask == originalStyle)
    #expect(window.titlebarAppearsTransparent == titlebarWasTransparent)

    backdrop.removeFromSuperview()

    #expect(window.backgroundColor == originalColor)
    #expect(window.isOpaque == wasOpaque)
}

@MainActor
@Test func unattachedWindowAccessorDoesNotReportFalseSuspension() {
    let accessor = WindowAccessorView()
    var activities: [RuntimePresentationActivity] = []
    accessor.activityDidChange = { activities.append($0) }

    accessor.applyCurrentWindowState()
    accessor.stopObserving()

    #expect(activities.isEmpty)
}

@MainActor
@Test func initiallyHiddenWindowDoesNotReportFalseSuspension() {
    let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
        styleMask: [.titled, .closable],
        backing: .buffered,
        defer: false
    )
    let accessor = WindowAccessorView()
    var activities: [RuntimePresentationActivity] = []
    accessor.activityDidChange = { activities.append($0) }

    let styleMask = window.styleMask
    let backgroundColor = window.backgroundColor
    let wasOpaque = window.isOpaque
    let hadTransparentTitlebar = window.titlebarAppearsTransparent
    window.contentView = accessor
    accessor.applyCurrentWindowState()
    accessor.stopObserving()

    #expect(!window.isVisible)
    #expect(window.easyTierWindowRole == .main)
    #expect(window.styleMask == styleMask)
    #expect(window.backgroundColor == backgroundColor)
    #expect(window.isOpaque == wasOpaque)
    #expect(window.titlebarAppearsTransparent == hadTransparentTitlebar)
    #expect(activities.isEmpty)
}

@Test func windowRenderEligibilityRequiresAnActuallyVisibleWindow() {
    #expect(WindowRenderEligibility.evaluate(
        screenAvailable: true,
        sessionActive: true,
        windowAttached: true,
        windowVisible: true,
        windowMiniaturized: false,
        windowOcclusionVisible: true
    ))

    #expect(!WindowRenderEligibility.evaluate(
        screenAvailable: true,
        sessionActive: true,
        windowAttached: true,
        windowVisible: true,
        windowMiniaturized: false,
        windowOcclusionVisible: false
    ))

    #expect(!WindowRenderEligibility.evaluate(
        screenAvailable: false,
        sessionActive: true,
        windowAttached: true,
        windowVisible: true,
        windowMiniaturized: false,
        windowOcclusionVisible: true
    ))
}
