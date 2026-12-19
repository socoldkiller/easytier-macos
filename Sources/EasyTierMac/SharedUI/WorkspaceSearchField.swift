import SwiftUI

struct WorkspaceSearchField: View {
    @Binding var text: String
    var prompt: String
    var resultCount: Int?
    var totalCount: Int?
    var focusShortcut: KeyboardShortcut?
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Button {
                isFocused = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(focusShortcut)
            .accessibilityLabel(Text(prompt))

            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onExitCommand {
                    if text.isEmpty {
                        isFocused = false
                    } else {
                        text = ""
                    }
                }

            if let resultCount, let totalCount, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("\(resultCount)/\(totalCount)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if !text.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") {
                    text = ""
                    isFocused = true
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Clear search")
            }
        }
        .modifier(FrostedFieldBackground())
    }
}
