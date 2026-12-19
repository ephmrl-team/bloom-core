import Foundation

public nonisolated struct EncryptedSyncKey: Codable, Hashable, Sendable {
    public var ciphertext: String
    public var nonce: String
}
