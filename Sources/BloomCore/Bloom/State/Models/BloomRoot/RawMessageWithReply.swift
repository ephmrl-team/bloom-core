import Foundation

public nonisolated struct RawMessageWithReply: Codable, Identifiable, Hashable, Sendable {
    public var rawMessage: RawMessage
    public var replyToMessage: RawMessage?

    public var id: Int {
        rawMessage.id
    }

    public var version: String {
        rawMessage.version
    }

    public var ciphertext: String {
        rawMessage.ciphertext
    }

    public var nonce: String {
        rawMessage.nonce
    }

    public var salt: String {
        rawMessage.salt
    }

    public var chatId: Int {
        rawMessage.chatId
    }

    public var replyTo: Int? {
        rawMessage.replyTo
    }

    public var threadRootId: Int? {
        rawMessage.threadRootId
    }

    public var clientMessageId: String? {
        rawMessage.clientMessageId
    }

    public enum CodingKeys: String, CodingKey {
        case replyTo = "reply_to"
        case replyToMessage = "reply_to_message"
    }

    public init(rawMessage: RawMessage, replyToMessage: RawMessage? = nil) {
        self.rawMessage = rawMessage
        self.replyToMessage = replyToMessage
    }

    public init(from decoder: Decoder) throws {
        rawMessage = try RawMessage(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        replyToMessage = try container.decodeIfPresent(RawMessage.self, forKey: .replyToMessage)

        if replyToMessage == nil, rawMessage.replyTo != nil {
            replyToMessage = try? container.decode(RawMessage.self, forKey: .replyTo)
        }
        if let replyToMessage {
            rawMessage.replyTo = replyToMessage.id
        }
    }

    public func encode(to encoder: Encoder) throws {
        try rawMessage.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(replyToMessage, forKey: .replyToMessage)
    }
}
