import Foundation

public nonisolated struct ChatDeletedEvent: Codable, Hashable, Sendable {
    public var type: String
    public var chatId: Int
    public var forEveryone: Bool
    public var deletedAt: Date?

    public enum CodingKeys: String, CodingKey {
        case type
        case chatId = "chat_id"
        case forEveryone = "for_everyone"
        case deletedAt = "deleted_at"
    }

    public init(
        type: String = "chat.deleted",
        chatId: Int,
        forEveryone: Bool = false,
        deletedAt: Date? = nil
    ) {
        self.type = type
        self.chatId = chatId
        self.forEveryone = forEveryone
        self.deletedAt = deletedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decodeIfPresent(String.self, forKey: .type) ?? "chat.deleted"
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        forEveryone = try container.decodeIfPresent(Bool.self, forKey: .forEveryone) ?? false
        deletedAt = try? container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }
}
