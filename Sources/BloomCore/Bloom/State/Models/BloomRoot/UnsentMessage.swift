import Foundation

public nonisolated struct UnsentMessage: Codable, Identifiable, Hashable, Sendable {
    public var id: Int64
    public var chatId: Int
    public var replyTo: Int?
    public var content: String
    public var attachments: [MediaAttachment]
    public var preview: LinkPreview?
    public var clientMessageId: String
    public var timestamp: Int64
    public var createdAt: Date

    public enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case replyTo = "reply_to"
        case content
        case attachments
        case preview
        case clientMessageId = "client_message_id"
        case timestamp
        case createdAt = "created_at"
    }

    public init(
        id: Int64,
        chatId: Int,
        replyTo: Int? = nil,
        content: String,
        attachments: [MediaAttachment] = [],
        preview: LinkPreview? = nil,
        clientMessageId: String,
        timestamp: Int64,
        createdAt: Date
    ) {
        self.id = id
        self.chatId = chatId
        self.replyTo = replyTo
        self.content = content
        self.attachments = attachments
        self.preview = preview
        self.clientMessageId = clientMessageId
        self.timestamp = timestamp
        self.createdAt = createdAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int64.self, forKey: .id) ?? 0
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        replyTo = try container.decodeIfPresent(Int.self, forKey: .replyTo)
        content = try container.decodeIfPresent(String.self, forKey: .content) ?? ""
        attachments = try container.decodeIfPresent([MediaAttachment].self, forKey: .attachments) ?? []
        preview = try? container.decodeIfPresent(LinkPreview.self, forKey: .preview)
        clientMessageId = try container.decodeIfPresent(String.self, forKey: .clientMessageId) ?? ""
        timestamp = try container.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .distantPast
    }
}
