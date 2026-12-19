import Foundation

public nonisolated struct MessageSeenEvent: Codable, Hashable, Sendable {
    public var type: String
    public var userId: String
    public var chatId: Int
    public var seenAt: Date
    public var lastReadMessageId: Int
    public var messages: [Int]

    public enum CodingKeys: String, CodingKey {
        case type
        case userId = "user_id"
        case chatId = "chat_id"
        case seenAt = "seen_at"
        case lastReadMessageId = "last_read_message_id"
        case messages
    }
}
