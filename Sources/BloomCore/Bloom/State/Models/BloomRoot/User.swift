import Foundation

public nonisolated struct User: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var username: String
    public var displayName: String?
    public var description: String?
    public var avatar: String?
    public var avatarThumbhash: String?
    public var mlKem768PublicKey: String
    public var x448PublicKey: String
    public var ed448PublicKey: String
    public var date: Date
    public var isBlocked: Bool = false

    public enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName = "display_name"
        case description
        case avatar
        case avatarThumbhash = "avatar_thumbhash"
        case mlKem768PublicKey = "ml_kem768_public_key"
        case x448PublicKey = "x448_public_key"
        case ed448PublicKey = "ed448_public_key"
        case date
        case isBlocked = "is_blocked"
    }
}

public extension User {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: container.decode(String.self, forKey: .id),
            username: container.decode(String.self, forKey: .username),
            displayName: container.decodeIfPresent(String.self, forKey: .displayName),
            description: container.decodeIfPresent(String.self, forKey: .description),
            avatar: container.decodeIfPresent(String.self, forKey: .avatar),
            avatarThumbhash: container.decodeIfPresent(String.self, forKey: .avatarThumbhash),
            mlKem768PublicKey: container.decode(String.self, forKey: .mlKem768PublicKey),
            x448PublicKey: container.decode(String.self, forKey: .x448PublicKey),
            ed448PublicKey: container.decode(String.self, forKey: .ed448PublicKey),
            date: container.decode(Date.self, forKey: .date),
            isBlocked: container.decodeIfPresent(Bool.self, forKey: .isBlocked) ?? false
        )
    }
}
