import SwiftUI

struct FrostedFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .modifier(FrostedFieldBackground())
    }
}

struct FrostedFieldBackground: ViewModifier {
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        content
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
