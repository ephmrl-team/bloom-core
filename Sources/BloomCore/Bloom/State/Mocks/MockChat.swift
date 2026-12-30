//
//  MockChat.swift
//  Bloom
//

#if DEBUG
    import CryptoKit
    import Foundation

    public struct MockChat {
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

    }
#endif
