import AppKit
import EasyTierShared
import SwiftUI

enum WindowRenderEligibility {
    static func evaluate(
        screenAvailable: Bool,
        sessionActive: Bool,
        windowAttached: Bool,
        windowVisible: Bool,
        windowMiniaturized: Bool,
        windowOcclusionVisible: Bool
    ) -> Bool {
        screenAvailable
            && sessionActive
            && windowAttached
            && windowVisible
            && !windowMiniaturized
            && windowOcclusionVisible
    }
}

enum WindowPresentationActivityResolver {
    static func evaluate(
        renderEligible: Bool,
        applicationActive: Bool,
        windowKey: Bool
    ) -> RuntimePresentationActivity {
        guard renderEligible else { return .suspended }
        return applicationActive && windowKey ? .interactive : .visibleInactive
    }
}

enum EasyTierWindowRole: String, CaseIterable {
    case main
    case settings

    var identifier: NSUserInterfaceItemIdentifier {
        NSUserInterfaceItemIdentifier(rawValue)
    }

    init?(identifier: NSUserInterfaceItemIdentifier?) {
        guard let identifier else { return nil }
        self.init(rawValue: identifier.rawValue)
    }
}

private struct WindowPresentationActivityKey: EnvironmentKey {
    static let defaultValue: RuntimePresentationActivity = .interactive
}

extension EnvironmentValues {
    var windowPresentationActivity: RuntimePresentationActivity {
        get { self[WindowPresentationActivityKey.self] }
        set { self[WindowPresentationActivityKey.self] = newValue }
    }
}

struct WindowAccessor: NSViewRepresentable {
    var role: EasyTierWindowRole
    var activityDidChange: ((RuntimePresentationActivity) -> Void)?

    func makeNSView(context: Context) -> WindowAccessorView {
        let view = WindowAccessorView()
        update(view)
        return view
    }

    func updateNSView(_ view: WindowAccessorView, context: Context) {
        update(view)
    }

    static func dismantleNSView(_ view: WindowAccessorView, coordinator: ()) {
        view.stopObserving()
    }

    private func update(_ view: WindowAccessorView) {
        view.role = role
        view.activityDidChange = activityDidChange
        view.applyCurrentWindowState()
    }
}

@MainActor
final class WindowAccessorView: NSView {
    var role: EasyTierWindowRole = .main
    var activityDidChange: ((RuntimePresentationActivity) -> Void)?

    private var lastActivity: RuntimePresentationActivity?
    private var hasPresentedVisibleActivity = false
    private var screenAvailable = true
    private var sessionActive = true
    nonisolated(unsafe) private var windowObservers: [NSObjectProtocol] = []
    private var notificationTasks: [Task<Void, Never>] = []

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        window.identifier = role.identifier
        installWindowObservers(for: window)
        installGlobalObserversIfNeeded()
        applyCurrentWindowState()
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow !== window {
            removeWindowObservers()
            if hasPresentedVisibleActivity {
                reportActivity(.suspended)
            }
        }
        super.viewWillMove(toWindow: newWindow)
    }

    func applyCurrentWindowState() {
        guard let window else {
            if hasPresentedVisibleActivity {
                reportActivity(.suspended)
            }
            return
        }
        reportCurrentActivity(for: window)
    }

    func stopObserving() {
        removeWindowObservers()
        for task in notificationTasks {
            task.cancel()
        }
        notificationTasks = []
        if hasPresentedVisibleActivity {
            reportActivity(.suspended)
            hasPresentedVisibleActivity = false
        }
    }

    private func reportCurrentActivity(for window: NSWindow) {
        let renderable = WindowRenderEligibility.evaluate(
            screenAvailable: screenAvailable,
            sessionActive: sessionActive,
            windowAttached: true,
            windowVisible: window.isVisible,
            windowMiniaturized: window.isMiniaturized,
            windowOcclusionVisible: window.occlusionState.contains(.visible)
        )

        let activity = WindowPresentationActivityResolver.evaluate(
            renderEligible: renderable,
            applicationActive: NSApplication.shared.isActive,
            windowKey: window.isKeyWindow
        )
        guard activity != .suspended || hasPresentedVisibleActivity else { return }
        if activity != .suspended {
            hasPresentedVisibleActivity = true
        }
        reportActivity(activity)
    }

    private func reportActivity(_ activity: RuntimePresentationActivity) {
        guard lastActivity != activity else { return }
        lastActivity = activity
        activityDidChange?(activity)
    }

    private func installWindowObservers(for window: NSWindow) {
        removeWindowObservers()
        let names: [Notification.Name] = [
            NSWindow.didBecomeKeyNotification,
            NSWindow.didResignKeyNotification,
            NSWindow.didChangeOcclusionStateNotification,
            NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification,
        ]
        windowObservers = names.map { name in
            NotificationCenter.default.addObserver(
                forName: name,
                object: window,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.applyCurrentWindowState()
                }
            }
        }
    }

    private func installGlobalObserversIfNeeded() {
        guard notificationTasks.isEmpty else { return }
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        notificationTasks = [
            notificationTask(center: NotificationCenter.default, name: NSApplication.didBecomeActiveNotification) { view in
                view.applyCurrentWindowState()
            },
            notificationTask(center: NotificationCenter.default, name: NSApplication.didResignActiveNotification) { view in
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.screensDidSleepNotification) { view in
                view.screenAvailable = false
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.screensDidWakeNotification) { view in
                view.screenAvailable = true
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.willSleepNotification) { view in
                view.screenAvailable = false
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.didWakeNotification) { view in
                view.screenAvailable = true
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.sessionDidResignActiveNotification) { view in
                view.sessionActive = false
                view.applyCurrentWindowState()
            },
            notificationTask(center: workspaceCenter, name: NSWorkspace.sessionDidBecomeActiveNotification) { view in
                view.sessionActive = true
                view.applyCurrentWindowState()
            },
        ]
    }

    private func notificationTask(
        center: NotificationCenter,
        name: Notification.Name,
        action: @escaping @MainActor (WindowAccessorView) -> Void
    ) -> Task<Void, Never> {
        Task { @MainActor [weak self] in
            let notifications = center.notifications(named: name)
            for await _ in notifications {
                guard !Task.isCancelled, let self else { break }
                action(self)
            }
        }
    }

    private func removeWindowObservers() {
        for observer in windowObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        windowObservers = []
    }

    deinit {
        for observer in windowObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        for task in notificationTasks {
            task.cancel()
        }
    }
}
