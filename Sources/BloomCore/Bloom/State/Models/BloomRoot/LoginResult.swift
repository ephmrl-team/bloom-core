import Foundation

public nonisolated struct LoginResult: Codable, Hashable, Sendable {
    public var userJSON: Data?

    public enum CodingKeys: String, CodingKey {
        case userJSON = "user_json"
    }
}
