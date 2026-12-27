import EasyTierShared
import SwiftUI

struct SecureModeFields: View {
    @Environment(AppContext.self) private var appContext
    @Binding var config: NetworkConfig
    @State private var editingKey = false
    @State private var keyInput = ""
    @State private var saving = false
    @State private var errorMessage: String?
    @State private var generateKey = false

    private var publicKey: String? { config.secure_mode?.local_public_key }

    var body: some View {
        FieldRow("Secure Mode") {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Toggle("Secure Mode", isOn: Binding(
                        get: { config.secure_mode?.enabled == true },
                        set: { enabled in
                            if enabled && publicKey == nil {
                                presentEditor()
                            } else {
                                config.secure_mode?.enabled = enabled
                            }
                        }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    Button(publicKey == nil ? "Set Up Key…" : "Replace Key…") { presentEditor() }
                    if publicKey != nil {
                        Label("Keychain", systemImage: "key")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
                if let publicKey {
                    Text(publicKey)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .accessibilityLabel("Local public key: \(publicKey)")
                }
                if config.secure_mode?.enabled == true {
                    if config.peer_urls.contains(where: { config.peer_public_keys?[$0] == nil }) {
                        Text("Add the public key for each shared relay to verify its identity.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text("For a device credential, leave the network secret empty. Use a shared secret for a regular network.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .sheet(isPresented: $editingKey, onDismiss: { keyInput = "" }) { keyEditor }
    }

    private func presentEditor() {
        keyInput = ""
        generateKey = false
        errorMessage = nil
        editingKey = true
    }

    private var keyEditor: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Secure Mode Identity").font(.title2.bold())
            Picker("Key source", selection: $generateKey) {
                Text("Import private key").tag(false)
                Text("Generate key pair").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if generateKey {
                Text("A new key pair creates a new device identity. A credential network must authorize it before you can join.")
            } else {
                SecureField("Base64 private key", text: $keyInput)
                    .textFieldStyle(.roundedBorder)
                    .privacySensitive()
            }
            Text("The key stays in this Mac’s Keychain. Connecting while unlocked requires no additional private key prompt.")
                .foregroundStyle(.secondary)
            if publicKey != nil {
                Text("Saving replaces the previous private key and enables Secure Mode. Keep a backup if you need the old identity.")
                    .foregroundStyle(.orange)
            }
            if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button("Cancel") { editingKey = false }.keyboardShortcut(.cancelAction)
                Button(publicKey == nil ? "Save and Enable" : "Replace and Enable") {
                    saveIdentity()
                }
                .disabled(!generateKey && keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .disabled(saving)
        .interactiveDismissDisabled(saving)
        .padding(22)
        .frame(width: 450)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func saveIdentity() {
        let id = config.id
        let input = generateKey ? nil : keyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        saving = true
        Task {
            defer { saving = false }
            do {
                let settings = try await appContext.workspace.store.installSecureModeIdentity(configID: id, privateKey: input)
                if config.id == id { config.secure_mode = settings }
                editingKey = false
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
