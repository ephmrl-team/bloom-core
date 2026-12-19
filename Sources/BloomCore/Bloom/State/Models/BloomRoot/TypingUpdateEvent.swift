import Foundation

public nonisolated struct TypingUpdateEvent: Codable, Hashable, Sendable {
    public var type: String
    public var chatId: Int
    public var userId: String
    public var isTyping: Bool

    public enum CodingKeys: String, CodingKey {
        case type
        case chatId = "chat_id"
        case userId = "user_id"
        case isTyping = "is_typing"
    }
}
