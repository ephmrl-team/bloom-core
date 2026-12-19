import Foundation

public nonisolated struct UserBlockState: Decodable, Equatable, Sendable {
    public var userID: String
    public var isBlocked: Bool

    public enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case isBlocked = "is_blocked"
    }
}
