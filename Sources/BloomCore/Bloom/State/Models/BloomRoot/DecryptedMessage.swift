import Foundation

public nonisolated struct DecryptedMessage: Codable, Identifiable, Hashable, Sendable {
    public var id: Int
    public var chatId: Int?
    public var clientMessageId: String?
    /// The root message of the thread this message belongs to; nil for a root itself.
    public var threadRootId: Int?
    public var content: String
    public var attachments: [MediaAttachment]
    public var preview: LinkPreview?
    public var authorId: String
    public var timestamp: Int64
    public var createdAt: Date
    /// Server-side thread summary, present when this message is part of a thread.
    public var thread: MessageThreadInfo?

    public var date: Date {
        createdAt > .distantPast
            ? createdAt
            : Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
    }

    public enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case clientMessageId = "client_message_id"
        case threadRootId = "thread_root_id"
        case content
        case attachments
        case preview
        case authorId = "author_id"
        case timestamp
        case createdAt = "created_at"
        case thread
    }

    public init(
        id: Int,
        chatId: Int? = nil,
        clientMessageId: String? = nil,
        threadRootId: Int? = nil,
        content: String,
        authorId: String,
        timestamp: Int64,
        createdAt: Date,
        thread: MessageThreadInfo? = nil,
        attachments: [MediaAttachment] = [],
        preview: LinkPreview? = nil
    ) {
        self.id = id
        self.chatId = chatId
        self.clientMessageId = clientMessageId
        self.threadRootId = threadRootId
        self.content = content
        self.attachments = attachments
        self.preview = preview
        self.authorId = authorId
        self.timestamp = timestamp
        self.createdAt = createdAt
        self.thread = thread
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId)
        clientMessageId = try container.decodeIfPresent(String.self, forKey: .clientMessageId)
        threadRootId = try container.decodeIfPresent(Int.self, forKey: .threadRootId)
        content = try container.decodeIfPresent(String.self, forKey: .content) ?? ""
        attachments = try container.decodeIfPresent([MediaAttachment].self, forKey: .attachments) ?? []
        // A malformed preview is decoration: it must not drop the message itself.
        preview = try? container.decodeIfPresent(LinkPreview.self, forKey: .preview)
        authorId = try container.decodeIfPresent(String.self, forKey: .authorId) ?? ""
        timestamp = try container.decodeIfPresent(Int64.self, forKey: .timestamp) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .distantPast
        thread = try container.decodeIfPresent(MessageThreadInfo.self, forKey: .thread)
    }
}

public nonisolated struct MessageThreadInfo: Codable, Hashable, Sendable {
    public var rootId: Int
    public var replyCount: Int
    public var lastReplyId: Int?

    public enum CodingKeys: String, CodingKey {
        case rootId = "root_id"
        case replyCount = "reply_count"
        case lastReplyId = "last_reply_id"
    }

    public init(rootId: Int = 0, replyCount: Int = 0, lastReplyId: Int? = nil) {
        self.rootId = rootId
        self.replyCount = replyCount
        self.lastReplyId = lastReplyId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rootId = try container.decodeIfPresent(Int.self, forKey: .rootId) ?? 0
        replyCount = try container.decodeIfPresent(Int.self, forKey: .replyCount) ?? 0
        lastReplyId = try container.decodeIfPresent(Int.self, forKey: .lastReplyId)
    }
}
