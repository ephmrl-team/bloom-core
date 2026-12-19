import Foundation

public nonisolated struct Chat: Codable, Identifiable, Hashable, Sendable {
    public var rawChat: RawChat
    public var lastMessage: RawMessageWithReply?
    public var lastReadMessage: RawMessageWithReply?
    public var readState: ChatReadState?
    public var unreadCount: Int?

    public var id: Int {
        rawChat.id
    }

    public var members: [User]? {
        rawChat.members
    }

    public var handshake: Handshake? {
        rawChat.handshake
    }

    public var title: String? {
        rawChat.title
    }

    public var type: String {
        rawChat.type
    }

    public var createdAt: Date {
        rawChat.createdAt
    }

    public enum CodingKeys: String, CodingKey {
        case lastMessage = "last_message"
        case lastReadMessage = "last_read_message"
        case readState = "read_state"
        case unreadCount = "unread_count"
    }

    public init(
        rawChat: RawChat,
        lastMessage: RawMessageWithReply? = nil,
        lastReadMessage: RawMessageWithReply? = nil,
        readState: ChatReadState? = nil,
        unreadCount: Int? = nil
    ) {
        self.rawChat = rawChat
        self.lastMessage = lastMessage
        self.lastReadMessage = lastReadMessage
        self.readState = readState
        self.unreadCount = unreadCount
    }

    public init(from decoder: Decoder) throws {
        rawChat = try RawChat(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lastMessage = try container.decodeIfPresent(RawMessageWithReply.self, forKey: .lastMessage)
        lastReadMessage = try container.decodeIfPresent(RawMessageWithReply.self, forKey: .lastReadMessage)
        readState = try container.decodeIfPresent(ChatReadState.self, forKey: .readState)
        unreadCount = try container.decodeIfPresent(Int.self, forKey: .unreadCount)
    }

    public func encode(to encoder: Encoder) throws {
        try rawChat.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(lastMessage, forKey: .lastMessage)
        try container.encodeIfPresent(lastReadMessage, forKey: .lastReadMessage)
        try container.encodeIfPresent(readState, forKey: .readState)
        try container.encodeIfPresent(unreadCount, forKey: .unreadCount)
    }
}
