import Foundation

public nonisolated struct RegisterResult: Codable, Hashable, Sendable {
    public var user: User?
    public var rawRecoveryKey: String

    public enum CodingKeys: String, CodingKey {
        case user
        case rawRecoveryKey = "raw_recovery_key"
    }
}
