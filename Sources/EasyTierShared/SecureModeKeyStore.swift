import Foundation
import LocalAuthentication
import Security

package protocol SecureModeKeyStoring: Sendable {
    func insert(_ key: Data, account: String) async throws -> Bool
    func read(account: String) async throws -> Data
    func remove(account: String) async throws
}

/// One immutable item per local configuration and public key. Rotating the key
/// never overwrites the old item before the new SQLite transaction commits.
package actor SecureModeKeyStore: SecureModeKeyStoring {
    private let service: String
    private let keychain: any NetworkSecretKeychainClient

    package init(service: String = "com.kkrainbow.easytier.mac.secure-mode") {
        self.init(service: service, keychain: SystemNetworkSecretKeychainClient())
    }

    init(service: String, keychain: any NetworkSecretKeychainClient) {
        self.service = service
        self.keychain = keychain
    }

    private func query(_ account: String) -> [String: Any] {
        let context = LAContext()
        context.interactionNotAllowed = true
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecUseDataProtectionKeychain as String: true,
            kSecAttrSynchronizable as String: false,
            kSecUseAuthenticationContext as String: context,
        ]
    }

    package func insert(_ key: Data, account: String) throws -> Bool {
        var item = query(account)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        item[kSecValueData as String] = key
        let status = keychain.add(item)
        if status == errSecDuplicateItem {
            guard try read(account: account) == key else { throw SecureModeKeyError.mismatch }
            return false
        }
        try check(status)
        return true
    }

    package func read(account: String) throws -> Data {
        var item = query(account)
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        let (status, result) = keychain.copyMatching(item)
        try check(status)
        guard let key = result as? Data, key.count == 32 else { throw NetworkSecretStoreError.invalidData }
        return key
    }

    package func remove(account: String) throws {
        let status = keychain.delete(query(account))
        if status != errSecItemNotFound { try check(status) }
    }

    private func check(_ status: OSStatus) throws {
        switch status {
        case errSecSuccess: return
        case errSecItemNotFound: throw SecureModeKeyError.missing
        case errSecInteractionNotAllowed: throw SecureModeKeyError.locked
        case errSecMissingEntitlement: throw NetworkSecretStoreError.missingEntitlement
        default: throw NetworkSecretStoreError.keychain(status)
        }
    }
}
