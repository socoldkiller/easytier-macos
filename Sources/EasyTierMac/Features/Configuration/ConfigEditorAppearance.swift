import SwiftUI

struct ConfigEditorAppearance: ViewModifier {
    @Environment(\.mainWindowFrostedBackdropEnabled) private var usesFrostedBackdrop

    func body(content: Content) -> some View {
        if usesFrostedBackdrop {
            content
                .groupBoxStyle(FrostedConfigSectionStyle())
                .textFieldStyle(FrostedConfigFieldStyle())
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

private struct FrostedConfigFieldStyle: TextFieldStyle {
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes

    func _body(configuration: TextField<Self._Label>) -> some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        configuration
            .textFieldStyle(.plain)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(.primary.opacity(0.05), in: shape)
            .overlay {
                shape.strokeBorder(
                    .primary.opacity(showButtonShapes ? 0.35 : 0.1),
                    lineWidth: showButtonShapes ? 1 : 0.5
                )
                .allowsHitTesting(false)
            }
    }
}
