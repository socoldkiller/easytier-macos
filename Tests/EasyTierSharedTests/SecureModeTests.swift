import CryptoKit
import Foundation
import Testing
@testable import EasyTierShared

private actor TestSecureModeKeys: SecureModeKeyStoring {
    private var keys: [String: Data] = [:]
    private(set) var reads = 0
    var isEmpty: Bool { keys.isEmpty }
    var count: Int { keys.count }

    func insert(_ key: Data, account: String) -> Bool {
        keys.updateValue(key, forKey: account) == nil
    }

    func read(account: String) throws -> Data {
        reads += 1
        guard let key = keys[account] else { throw SecureModeKeyError.missing }
        return key
    }

    func remove(account: String) { keys[account] = nil }
}

private struct SecureModeFixture {
    let key = Curve25519.KeyAgreement.PrivateKey()
    let peer = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation.base64EncodedString()
    var secret: String { key.rawRepresentation.base64EncodedString() }
    var publicKey: String { key.publicKey.rawRepresentation.base64EncodedString() }
    var toml: String {
        """
        instance_name = "fixture"
        instance_id = "bb44e51b-a725-4cfa-8d7e-0492a5c9662d"
        dhcp = true
        dhcpv6 = false
        listeners = []
        [network_identity]
        network_name = "fixture"
        [[peer]]
        uri = "wss://example.org:11011/"
        peer_public_key = "\(peer)"
        [[peer]]
        uri = "tcp://example.org:11010"
        [secure_mode]
        enabled = true
        local_private_key = "\(secret)"
        local_public_key = "\(publicKey)"
        [flags]
        no_tun = true
        """
    }
}

@MainActor
@Test func secureModeSurvivesImportEditReloadAndRestartWithoutPrompting() async throws {
    let fixture = SecureModeFixture()
    let keys = TestSecureModeKeys()
    let passwords = MemoryNetworkSecretStore()
    let storage = EasyTierStorage.isolatedForTesting()
    defer { try? FileManager.default.removeItem(at: storage.baseDirectory) }
    let client = RecordingToggleClient()
    let store = EasyTierAppStore(client: client, storage: storage, networkSecretStore: passwords, secureModeKeyStore: keys)
    await store.importTOML(fixture.toml)
    #expect(store.lastError == nil)
    var config = try #require(store.selectedConfig)
    config.hostname = "edited"
    try await store.updateConfig(id: config.id, with: config, saveImmediately: true)
    await store.save()
    let snapshot = try WorkspacePersistenceMapper.records(from: store.stateForStorage())
    let persisted = try #require(snapshot.configs.first?.tomlPayload)
    #expect(!persisted.contains("local_private_key"))
    #expect(!persisted.contains(fixture.secret))
    #expect(!store.logLines.contains { $0.text.contains(fixture.secret) })

    let restored = EasyTierAppStore(client: client, storage: storage, networkSecretStore: passwords, secureModeKeyStore: keys)
    await restored.load()
    restored.stopPolling()
    let saved = try #require(restored.selectedConfig)
    #expect(saved.hostname == "edited")
    #expect(saved.secure_mode?.local_public_key == fixture.publicKey)
    #expect(saved.secure_mode?.enabled == true)
    #expect(saved.dhcpv6 == false)
    #expect(saved.listener_urls.isEmpty)
    #expect(saved.peer_urls.count == 2)
    #expect(saved.peer_public_keys?[saved.peer_urls[0]] == fixture.peer)
    var invalid = saved
    invalid.peer_public_keys?[saved.peer_urls[0]] = "partial"
    if case .failed = await restored.applyConfigDraft(configID: saved.id, draft: invalid, replacing: nil) {
        #expect(restored.selectedConfig == saved)
    } else {
        Issue.record("An invalid pin must not overwrite the saved configuration")
    }
    let preview = try await restored.exportSelectedTOML()
    #expect(!preview.contains("local_private_key"))
    #expect(await keys.reads == 0)
    await restored.runSelectedConfig()
    let running = NetworkInstance(instance_id: saved.id, name: saved.network_name, running: true)
    await restored.restartSelectedConfig(replacing: running)
    #expect(client.runTOMLs.count == 2)
    for toml in client.runTOMLs {
        #expect(toml.contains(fixture.secret))
        #expect(toml.contains(fixture.publicKey))
        #expect(toml.contains(fixture.peer))
        #expect(!toml.contains("network_secret"))
        #expect(try NetworkConfigTOMLCodec.decode(toml).listener_urls.isEmpty)
    }
    #expect(await keys.reads == 2)
    #expect(passwords.authenticationPurposes.isEmpty)
    let full = try await restored.exportSelectedTOML(options: .init(includeNetworkSecret: true))
    #expect(full.contains(fixture.secret))
    #expect(passwords.authenticationPurposes == [.export])
    await restored.deleteSelectedConfig()
    #expect(await keys.isEmpty)
}

@MainActor
@Test func secureModeMissingKeyDoesNotStopOrReplaceRunningInstance() async throws {
    let client = RecordingToggleClient()
    let keys = TestSecureModeKeys()
    let store = EasyTierAppStore(client: client, networkSecretStore: MemoryNetworkSecretStore(), secureModeKeyStore: keys)
    await store.importTOML(SecureModeFixture().toml)
    let config = try #require(store.selectedConfig)
    await keys.remove(account: try #require(config.secureModeAccount))
    await store.restartSelectedConfig(replacing: .init(instance_id: config.id, name: config.network_name, running: true))
    #expect(client.stoppedInstanceNames.isEmpty)
    #expect(client.runTOMLs.isEmpty)
    #expect(store.lastError?.contains("private key") == true)
    #expect(await keys.isEmpty)
}

@MainActor
@Test func secureModeRejectsMismatchedKeysAndNeverLogsPrivateMaterial() async throws {
    let fixture = SecureModeFixture()
    let keys = TestSecureModeKeys()
    let store = EasyTierAppStore(networkSecretStore: MemoryNetworkSecretStore(), secureModeKeyStore: keys)
    await store.importTOML(fixture.toml.replacingOccurrences(of: fixture.publicKey, with: fixture.peer))
    #expect(store.configs.isEmpty)
    #expect(await keys.isEmpty)
    #expect(store.lastError?.contains("does not match") == true)
    #expect(!store.logLines.contains { $0.text.contains(fixture.secret) })
}

@MainActor
@Test func secureModeGeneratedIdentityPersistsAndCanBeRotated() async throws {
    let keys = TestSecureModeKeys()
    let passwords = MemoryNetworkSecretStore()
    let store = EasyTierAppStore(networkSecretStore: passwords, secureModeKeyStore: keys)
    await store.importTOML("""
    network_identity = { network_name = "generated", network_secret = "separate" }
    [secure_mode]
    enabled = true
    """)
    let config = try #require(store.selectedConfig)
    #expect(config.secure_mode?.local_public_key != nil)
    #expect(passwords.secrets["generated"] == "separate")
    #expect(config.network_secret == nil)
    let before = try await store.secureModePrivateKey(for: config)
    let fixture = SecureModeFixture()
    let settings = try await store.installSecureModeIdentity(configID: config.id, privateKey: fixture.secret)
    #expect(settings.local_public_key == fixture.publicKey)
    #expect(before != fixture.secret)
    #expect(await keys.count == 1)
    let updated = try #require(store.selectedConfig)
    #expect(try await store.secureModePrivateKey(for: updated) == fixture.secret)
    #expect(throws: SecureModeKeyError.self) { try SecureModeIdentity(privateKey: nil, expectedPublicKey: fixture.publicKey) }
}

@MainActor
@Test func secureModeRejectsMalformedTOMLAndInvalidPeerKeys() async throws {
    let fixture = SecureModeFixture()
    let keys = TestSecureModeKeys()
    let store = EasyTierAppStore(networkSecretStore: MemoryNetworkSecretStore(), secureModeKeyStore: keys)
    await store.importTOML(fixture.toml.replacingOccurrences(of: fixture.peer, with: "bad-pin"))
    #expect(store.lastError?.contains("Peer public") == true)
    await store.importTOML(fixture.toml.replacingOccurrences(of: "local_private_key =", with: "local_private_key ?"))
    #expect(store.configs.isEmpty)
    #expect(await keys.isEmpty)
    #expect(!store.logLines.contains { $0.text.contains(fixture.secret) })
    #expect(store.lastError?.contains(fixture.secret) == false)
}

@MainActor
@Test func secureModeRollbackPreservesExistingIdentity() async throws {
    let keys = TestSecureModeKeys()
    let store = EasyTierAppStore(networkSecretStore: MemoryNetworkSecretStore(), secureModeKeyStore: keys)
    let (config, identity, _) = try NetworkConfigTOMLCodec.decodeImport(SecureModeFixture().toml)
    for preexisting in [false, true] {
        if preexisting {
            _ = await keys.insert(try #require(identity?.privateKey), account: try #require(config.secureModeAccount))
        }
        do {
            try await store.commitWithIdentity(identity, for: config) { throw CancellationError() }
            Issue.record("Expected save failure")
        } catch is CancellationError {}
        #expect(await keys.isEmpty == !preexisting)
    }
}
