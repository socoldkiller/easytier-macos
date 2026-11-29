import SwiftUI

struct SettingsForm<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Form {
            content
        }
        .formStyle(.grouped)
        .scrollIndicators(.hidden, axes: .vertical)
        .hideScrollViewScrollers()
    }
}

struct SettingsSwitch: View {
    let title: LocalizedStringKey
    @Binding var isOn: Bool

    init(
        _ title: LocalizedStringKey,
        isOn: Binding<Bool>
    ) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
            .toggleStyle(.switch)
            .controlSize(.small)
    }
}

struct BetaBadge: View {
    var body: some View {
        Text("Beta")
            .font(.caption2)
            .bold()
            .foregroundStyle(.orange)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.orange.opacity(0.12), in: .capsule)
            .accessibilityLabel("Beta feature")
    }
}

extension AppAppearanceSettings {
    var showsDockIconBinding: Binding<Bool> {
        Binding(
            get: { self.showsDockIcon },
            set: { self.showsDockIcon = $0 }
        )
    }
}
