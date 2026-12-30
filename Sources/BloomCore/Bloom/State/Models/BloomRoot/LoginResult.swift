import Foundation

public nonisolated struct LoginResult: Codable, Hashable, Sendable {
    public var user: User?

    public enum CodingKeys: String, CodingKey {
        case user
    }
}
