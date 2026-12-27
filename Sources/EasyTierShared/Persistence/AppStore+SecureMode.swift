import Foundation

extension NetworkConfig {
    var secureModeAccount: String? {
        secure_mode?.local_public_key.map { "\(instance_id):\($0)" }
    }
}

extension EasyTierAppStore {
    /// The private key only enters the runtime payload or an explicitly authorized export.
    func secureModePrivateKey(for config: NetworkConfig) async throws -> String {
        guard let account = config.secureModeAccount else { throw SecureModeKeyError.missing }
        let data = try await secureModeKeyStore.read(account: account)
        let encoded = data.base64EncodedString()
        _ = try SecureModeIdentity(privateKey: encoded, expectedPublicKey: config.secure_mode?.local_public_key)
        return encoded
    }

    func runtimeTOML(for config: NetworkConfig) async throws -> String {
        let key = config.secure_mode?.enabled == true ? try await secureModePrivateKey(for: config) : nil
        return try NetworkConfigTOMLCodec.encode(config, magicDNSSettings: magicDNSSettings, mode: .runtime, privateKey: key)
    }

    func commitWithIdentity(
        _ identity: SecureModeIdentity?,
        for config: NetworkConfig,
        commit: () async throws -> Void
    ) async throws {
        guard let identity, let account = config.secureModeAccount else { return try await commit() }
        let inserted = try await secureModeKeyStore.insert(identity.privateKey, account: account)
        do {
            try await commit()
        } catch {
            if inserted { await removeSecureModeKey(account: account) }
            throw error
        }
    }

    func removeSecureModeKey(account: String) async {
        do {
            try await secureModeKeyStore.remove(account: account)
        } catch {
            recordNotice("Could not remove the old Secure Mode key from Keychain: \(error.localizedDescription)")
        }
    }

    /// A nil input creates a new local identity. Never regenerate an unavailable saved key on connection.
    public func installSecureModeIdentity(configID: String, privateKey: String?) async throws -> SecureModeSettings {
        guard allowsLocalConfigurationMutation, let original = configs.first(where: { $0.id == configID }) else {
            throw EasyTierCoreError.operationFailed("Select a local network to change its key.")
        }
        let identity = try SecureModeIdentity(privateKey: privateKey)
        let settings = SecureModeSettings(enabled: true, local_public_key: identity.publicKey)
        var updated = original
        updated.secure_mode = settings
        try await commitWithIdentity(identity, for: updated) {
            guard allowsLocalConfigurationMutation,
                  let index = configs.firstIndex(where: { $0.id == configID }),
                  configs[index].secure_mode == original.secure_mode else { throw CancellationError() }
            var state = try stateForStorage()
            state.configs[index].secure_mode = settings
            try await commitPersistenceState(state)
        }
        if let previous = original.secureModeAccount, previous != updated.secureModeAccount {
            await removeSecureModeKey(account: previous)
        }
        return settings
    }
}
