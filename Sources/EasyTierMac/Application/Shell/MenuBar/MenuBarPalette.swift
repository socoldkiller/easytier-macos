import SwiftUI

enum MenuBarPalette {
    static let primaryText = Color.primary
    static let secondaryText = Color.secondary
    static let mutedText = Color.secondary.opacity(0.6)
    static let divider = Color.primary.opacity(0.14)
    static let rowHighlight = Color.primary.opacity(0.08)
    static let selectedRow = Color(nsColor: .controlAccentColor)
    static let selectedRowHorizontalInset: CGFloat = 6
    static let selectedRowVerticalInset: CGFloat = 3
    static let selectedRowContentHorizontalPadding: CGFloat = 8
    static let selectedRowContentVerticalPadding: CGFloat = 3
    static let selectedRowCornerRadius: CGFloat = 6
    static let connected = EasyTierColors.menuBarConnected
    static let selectedRowText = Color(nsColor: .selectedMenuItemTextColor)
}
