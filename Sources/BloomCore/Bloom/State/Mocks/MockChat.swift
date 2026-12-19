//
//  MockChat.swift
//  Bloom
//

#if DEBUG
    import CryptoKit
    import Foundation

    public struct MockChat: Encodable {
        public let id: Int
        public let title: String?
        public let type: String
        public let createdAt: Date
        public let me: User
        public let recipient: User
        public let lastMessage: DecryptedMessageWithReply?
        public let isMuted: Bool
        public let isPinned: Bool
        public let pinnedAt: Date?

        public var chatFingerprint: String {
            let digest = SHA256.hash(data: Data("\(id)|\(me.id)|\(recipient.id)".utf8))
            return digest.map { String(format: "%02x", $0) }.joined()
        }

        public enum CodingKeys: String, CodingKey {
            case id
            case title
            case type
            case createdAt = "created_at"
            case me
            case recipient
            case lastMessage = "last_message"
            case isMuted = "is_muted"
            case isPinned = "is_pinned"
            case pinnedAt = "pinned_at"
            case chatFingerprint = "chat_fingerprint"
        }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encodeIfPresent(title, forKey: .title)
            try container.encode(type, forKey: .type)
            try container.encode(createdAt, forKey: .createdAt)
            try container.encode(MockData.encoded(me), forKey: .me)
            try container.encode(MockData.encoded(recipient), forKey: .recipient)
            try container.encodeIfPresent(lastMessage, forKey: .lastMessage)
            try container.encode(isMuted, forKey: .isMuted)
            try container.encode(isPinned, forKey: .isPinned)
            try container.encodeIfPresent(pinnedAt, forKey: .pinnedAt)
            try container.encode(chatFingerprint, forKey: .chatFingerprint)
        }
    }
#endif
