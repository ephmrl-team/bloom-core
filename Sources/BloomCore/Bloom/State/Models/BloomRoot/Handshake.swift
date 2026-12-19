import Foundation

public nonisolated struct Handshake: Codable, Hashable, Sendable {
    public var version: String
    public var receiverCiphertext: String
    public var senderEphemeralX448: String
    public var senderSignature: String
    public var encryptedSyncKey: EncryptedSyncKey

    public enum CodingKeys: String, CodingKey {
        case version
        case receiverCiphertext = "receiver_ciphertext"
        case senderEphemeralX448 = "sender_ephemeral_x448"
        case senderSignature = "sender_signature"
        case encryptedSyncKey = "encrypted_sync_key"
    }
}
