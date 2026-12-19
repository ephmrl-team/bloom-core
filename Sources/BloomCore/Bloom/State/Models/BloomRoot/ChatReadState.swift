import Foundation

public nonisolated struct ChatReadState: Codable, Hashable, Sendable {
    public var lastReadMessageId: Int
    public var lastReadAt: Date?

    public enum CodingKeys: String, CodingKey {
        case lastReadMessageId = "last_read_message_id"
        case lastReadAt = "last_read_at"
    }
}
