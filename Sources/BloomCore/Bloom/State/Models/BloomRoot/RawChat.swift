import Foundation

public nonisolated struct RawChat: Codable, Hashable, Sendable {
    public var id: Int
    public var members: [User]?
    public var handshake: Handshake?
    public var title: String?
    public var type: String
    public var createdAt: Date
    // nil means the server did not report presence, which is not the same as offline.
    // swiftlint:disable:next discouraged_optional_boolean
    public var online: Bool?
    public var lastSeenAt: Date?
    // swiftlint:disable:next discouraged_optional_boolean
    public var isMuted: Bool?
    // swiftlint:disable:next discouraged_optional_boolean
    public var isPinned: Bool?
    public var pinnedAt: Date?

    public enum CodingKeys: String, CodingKey {
        case id
        case members
        case handshake
        case title
        case type
        case createdAt = "created_at"
        case online
        case lastSeenAt = "last_seen_at"
        case isMuted = "is_muted"
        case isPinned = "is_pinned"
        case pinnedAt = "pinned_at"
    }
}
