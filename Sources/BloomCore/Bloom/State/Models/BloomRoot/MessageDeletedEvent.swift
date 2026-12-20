import Foundation

public nonisolated struct MessageDeletedEvent: Codable, Hashable, Sendable {
    public var type: String
    public var id: Int
    public var chatId: Int
    public var messageIds: [Int]
    public var forEveryone: Bool
    public var deletedAt: Date?

    public enum CodingKeys: String, CodingKey {
        case type
        case id
        case chatId = "chat_id"
        case messageIds = "message_ids"
        case forEveryone = "for_everyone"
        case deletedAt = "deleted_at"
    }

    public init(
        type: String = "message.deleted",
        id: Int = 0,
        chatId: Int,
        messageIds: [Int],
        forEveryone: Bool = false,
        deletedAt: Date? = nil
    ) {
        self.type = type
        self.id = id
        self.chatId = chatId
        self.messageIds = messageIds
        self.forEveryone = forEveryone
        self.deletedAt = deletedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decodeIfPresent(String.self, forKey: .type) ?? "message.deleted"
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        messageIds = try container.decodeIfPresent([Int].self, forKey: .messageIds) ?? []
        forEveryone = try container.decodeIfPresent(Bool.self, forKey: .forEveryone) ?? false
        deletedAt = try? container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }
}
