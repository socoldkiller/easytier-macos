import CryptoKit
import Foundation

/// Only public metadata can travel through NetworkConfig, SQLite, or editor drafts.
public struct SecureModeSettings: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var local_public_key: String?

    public init(enabled: Bool, local_public_key: String? = nil) {
        self.enabled = enabled
        self.local_public_key = local_public_key
    }
}

struct SecureModeIdentity: Sendable {
    let privateKey: Data
    let publicKey: String

    init(privateKey input: String?, expectedPublicKey: String? = nil) throws {
        let key: Curve25519.KeyAgreement.PrivateKey
        if let input {
            guard let bytes = Data(base64Encoded: input), bytes.count == 32,
                  let parsed = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: bytes)
            else { throw TOMLCodecError.invalidValue("Secure Mode requires a 32-byte Base64 private key.") }
            key = parsed
        } else {
            guard expectedPublicKey == nil else { throw SecureModeKeyError.missing }
            key = Curve25519.KeyAgreement.PrivateKey()
        }
        privateKey = key.rawRepresentation
        publicKey = key.publicKey.rawRepresentation.base64EncodedString()
        if let expectedPublicKey, expectedPublicKey != publicKey {
            throw SecureModeKeyError.mismatch
        }
    }
}

enum SecureModeKeyError: LocalizedError {
    case missing, mismatch, locked

    var errorDescription: String? {
        switch self {
        case .missing: "The Secure Mode private key is missing. Import the original private key before connecting."
        case .mismatch: "The Secure Mode private key does not match the local public key."
        case .locked: "Unlock this Mac to use the Secure Mode private key, then try again."
        }
    }
}
