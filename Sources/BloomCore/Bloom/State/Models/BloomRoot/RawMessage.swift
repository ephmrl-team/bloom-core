import Foundation

public nonisolated struct RawMessage: Codable, Identifiable, Hashable, Sendable {
    public var id: Int
    public var version: String
    public var ciphertext: String
    public var nonce: String
    public var salt: String
    public var chatId: Int
    public var replyTo: Int?
    public var threadRootId: Int?
    public var clientMessageId: String?

    public enum CodingKeys: String, CodingKey {
        case id
        case version
        case ciphertext
        case nonce
        case salt
        case chatId = "chat_id"
        case replyTo = "reply_to"
        case threadRootId = "thread_root_id"
        case clientMessageId = "client_message_id"
    }

    public init(
        id: Int = 0,
        version: String = "",
        ciphertext: String = "",
        nonce: String = "",
        salt: String = "",
        chatId: Int = 0,
        replyTo: Int? = nil,
        threadRootId: Int? = nil,
        clientMessageId: String? = nil
    ) {
        self.id = id
        self.version = version
        self.ciphertext = ciphertext
        self.nonce = nonce
        self.salt = salt
        self.chatId = chatId
        self.replyTo = replyTo
        self.threadRootId = threadRootId
        self.clientMessageId = clientMessageId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        version = try container.decodeIfPresent(String.self, forKey: .version) ?? ""
        ciphertext = try container.decodeIfPresent(String.self, forKey: .ciphertext) ?? ""
        nonce = try container.decodeIfPresent(String.self, forKey: .nonce) ?? ""
        salt = try container.decodeIfPresent(String.self, forKey: .salt) ?? ""
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        replyTo = Self.decodeReplyToID(from: container)
        threadRootId = try container.decodeIfPresent(Int.self, forKey: .threadRootId)
        clientMessageId = try container.decodeIfPresent(String.self, forKey: .clientMessageId)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(version, forKey: .version)
        try container.encode(ciphertext, forKey: .ciphertext)
        try container.encode(nonce, forKey: .nonce)
        try container.encode(salt, forKey: .salt)
        try container.encode(chatId, forKey: .chatId)
        try container.encodeIfPresent(replyTo, forKey: .replyTo)
        try container.encodeIfPresent(threadRootId, forKey: .threadRootId)
        try container.encodeIfPresent(clientMessageId, forKey: .clientMessageId)
    }

    private static func decodeReplyToID(
        from container: KeyedDecodingContainer<CodingKeys>
    ) -> Int? {
        guard container.contains(.replyTo), (try? container.decodeNil(forKey: .replyTo)) != true else { return nil }

        if let id = try? container.decode(Int.self, forKey: .replyTo) {
            return id
        }
        if let message = try? container.decode(RawMessage.self, forKey: .replyTo) {
            return message.id
        }
        return nil
    }
}
