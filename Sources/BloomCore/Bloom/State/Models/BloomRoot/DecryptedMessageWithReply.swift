import Foundation

public nonisolated struct DecryptedMessageWithReply: Codable, Identifiable, Hashable, Sendable {
    public var message: DecryptedMessage
    public var replyTo: DecryptedMessage?
    /// When the other side read an own message; absent for incoming ones.
    public var seen: Date?

    public var id: Int {
        message.id
    }

    public var chatId: Int? {
        message.chatId
    }

    public var clientMessageId: String? {
        message.clientMessageId
    }

    public var threadRootId: Int? {
        message.threadRootId
    }

    public var thread: MessageThreadInfo? {
        message.thread
    }

    public var content: String {
        message.content
    }

    public var attachments: [MediaAttachment] {
        message.attachments
    }

    public var preview: LinkPreview? {
        message.preview
    }

    public var authorId: String {
        message.authorId
    }

    public var timestamp: Int64 {
        message.timestamp
    }

    public var createdAt: Date {
        message.createdAt
    }

    public var date: Date {
        message.date
    }

    public enum CodingKeys: String, CodingKey {
        case replyTo = "reply_to"
        case seen = "seen_at"
    }

    public init(message: DecryptedMessage, replyTo: DecryptedMessage? = nil, seen: Date? = nil) {
        self.message = message
        self.replyTo = replyTo
        self.seen = seen
    }

    public init(from decoder: Decoder) throws {
        message = try DecryptedMessage(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        replyTo = try container.decodeIfPresent(DecryptedMessage.self, forKey: .replyTo)
        // A read marker is decoration: a malformed date must not fail the whole message list.
        // The server sends either an ISO 8601 string or an epoch timestamp.
        if let date = try? container.decodeIfPresent(Date.self, forKey: .seen) {
            seen = date
        } else if let epoch = try? container.decodeIfPresent(Double.self, forKey: .seen) {
            seen = Date(timeIntervalSince1970: epoch > 1_000_000_000_000 ? epoch / 1000 : epoch)
        } else {
            seen = nil
        }
    }

    public func encode(to encoder: Encoder) throws {
        try message.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(replyTo, forKey: .replyTo)
        try container.encodeIfPresent(seen, forKey: .seen)
    }
}
