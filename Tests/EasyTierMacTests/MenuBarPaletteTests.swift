import SwiftUI
import Testing
@testable import EasyTierMac

@MainActor
@Test(arguments: [ColorScheme.light, .dark])
func menuBarHoverBackgroundFollowsSystemAccentColor(_ scheme: ColorScheme) {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme

    let background = MenuBarPalette.selectedRow.resolve(in: environment)
    let accent = Color(nsColor: .controlAccentColor).resolve(in: environment)
    #expect(background == accent)
}
