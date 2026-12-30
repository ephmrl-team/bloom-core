import Foundation

public nonisolated struct RecordingUpdateEvent: Codable, Hashable, Sendable {
    public var type: String
    public var chatId: Int
    public var userId: String
    public var isRecording: Bool

    public enum CodingKeys: String, CodingKey {
        case type
        case chatId = "chat_id"
        case userId = "user_id"
        case isRecording = "is_recording"
    }
}
