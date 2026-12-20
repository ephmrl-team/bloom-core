import Foundation

public nonisolated struct Draft: Codable, Hashable, Sendable {
    public var chatId: Int
    public var content: String
    public var updatedAt: Date?

    public enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case content
        case updatedAt = "updated_at"
    }

    public init(chatId: Int, content: String = "", updatedAt: Date? = nil) {
        self.chatId = chatId
        self.content = content
        self.updatedAt = updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        content = try container.decodeIfPresent(String.self, forKey: .content) ?? ""
        // Go marshals a zero time.Time for a missing draft; treat that as no timestamp.
        updatedAt = try? container.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
}
