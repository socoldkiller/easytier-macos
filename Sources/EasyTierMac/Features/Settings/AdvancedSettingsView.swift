import SwiftUI

struct AdvancedSettingsView: View {
    @Binding var rpcListenEnabled: Bool
    @Binding var rpcListenPort: Int
    @Binding var rpcPortalWhitelist: [String]
    let commit: () -> Void

    var body: some View {
        SettingsForm {
            RPCServerSettingsSection(
                isEnabled: $rpcListenEnabled,
                port: $rpcListenPort,
                whitelist: $rpcPortalWhitelist,
                commit: commit
            )

            HelperDiagnosticsSection()
        }
    }
}
