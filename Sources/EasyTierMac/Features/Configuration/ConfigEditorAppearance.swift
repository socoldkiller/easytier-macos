import SwiftUI

struct ConfigEditorAppearance: ViewModifier {
    @Environment(\.mainWindowFrostedBackdropEnabled) private var usesFrostedBackdrop

    func body(content: Content) -> some View {
        if usesFrostedBackdrop {
            content
                .groupBoxStyle(FrostedConfigSectionStyle())
                .textFieldStyle(FrostedFieldStyle())
                .padding(22)
        } else {
            content
                .textFieldStyle(.roundedBorder)
                .padding(18)
        }
    }
}

private struct FrostedConfigSectionStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.content
            .padding(.horizontal, 11)
            .padding(.vertical, 12)
    }
}
