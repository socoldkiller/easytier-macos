import SwiftUI

struct FrostedFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .modifier(FrostedFieldBackground())
    }
}

struct FrostedFieldBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background { FrostedFieldSurface(cornerRadius: 6) }
    }
}

struct FrostedFieldSurface: View {
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        shape
            .fill(.primary.opacity(0.05))
            .overlay {
                shape.strokeBorder(
                    .primary.opacity(showButtonShapes ? 0.35 : 0.1),
                    lineWidth: showButtonShapes ? 1 : 0.5
                )
            }
            .allowsHitTesting(false)
    }
}
