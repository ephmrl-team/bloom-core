import Foundation

public nonisolated struct RegisterResult: Codable, Hashable, Sendable {
    public var userJSON: Data?
    public var rawRecoveryKey: String

    public enum CodingKeys: String, CodingKey {
        case userJSON = "user_json"
        case rawRecoveryKey = "raw_recovery_key"
    }
}
