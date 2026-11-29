import Foundation
import Observation

@Observable
@MainActor
final class AppAppearanceSettings {
    var usesFrostedWindowBackground: Bool {
        didSet {
            userDefaults.set(usesFrostedWindowBackground, forKey: Self.frostedWindowBackgroundKey)
        }
    }

    var showsDockIcon: Bool {
        didSet {
            guard showsDockIcon != oldValue else { return }
            userDefaults.set(showsDockIcon, forKey: Self.showsDockIconKey)
            dockIconVisibility.applyDockIconVisibility(showsDockIcon)
        }
    }

    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private let dockIconVisibility: any DockIconVisibilityApplying

    init(
        userDefaults: UserDefaults,
        dockIconVisibility: any DockIconVisibilityApplying
    ) {
        self.userDefaults = userDefaults
        self.dockIconVisibility = dockIconVisibility
        usesFrostedWindowBackground = userDefaults.bool(forKey: Self.frostedWindowBackgroundKey)
        showsDockIcon = Self.persistedShowsDockIcon(userDefaults: userDefaults)
    }

    static func persistedShowsDockIcon(userDefaults: UserDefaults = .standard) -> Bool {
        guard userDefaults.object(forKey: showsDockIconKey) != nil else { return false }
        return userDefaults.bool(forKey: showsDockIconKey)
    }

    private static let frostedWindowBackgroundKey = "EasyTierGlassEffectsEnabled"
    private static let showsDockIconKey = "EasyTierShowsDockIcon"
}
