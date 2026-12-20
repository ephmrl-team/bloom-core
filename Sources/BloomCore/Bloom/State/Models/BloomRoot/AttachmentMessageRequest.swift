import Foundation

public nonisolated struct AttachmentMessageRequest: Codable, Hashable, Sendable {
    public var chatID: Int
    public var content: String
    public var attachments: [MediaAttachment]
    public var clientMessageID: String
    public var replyToID: Int

    public enum CodingKeys: String, CodingKey {
        case chatID = "chat_id"
        case content
        case attachments
        case clientMessageID = "client_message_id"
        case replyToID = "reply_to_id"
    }

    public init(
        chatID: Int,
        content: String = "",
        attachments: [MediaAttachment],
        clientMessageID: String,
        replyToID: Int = -1
    ) {
        self.chatID = chatID
        self.content = content
        self.attachments = attachments
        self.clientMessageID = clientMessageID
        self.replyToID = replyToID
    }
}
