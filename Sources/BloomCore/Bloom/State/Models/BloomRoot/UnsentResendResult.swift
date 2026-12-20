import Foundation

public nonisolated struct UnsentResendResult: Codable, Hashable, Sendable {
    public nonisolated struct Failure: Codable, Hashable, Sendable {
        public var id: Int64
        public var chatId: Int
        public var error: String

        public enum CodingKeys: String, CodingKey {
            case id
            case chatId = "chat_id"
            case error
        }
    }

    public var sent: [DecryptedMessageWithReply]
    public var failed: [Failure]

    public init(sent: [DecryptedMessageWithReply] = [], failed: [Failure] = []) {
        self.sent = sent
        self.failed = failed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sent = try container.decodeIfPresent([DecryptedMessageWithReply].self, forKey: .sent) ?? []
        failed = try container.decodeIfPresent([Failure].self, forKey: .failed) ?? []
    }
}
