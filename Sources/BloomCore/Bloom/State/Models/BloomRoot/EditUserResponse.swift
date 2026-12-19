import Foundation

public nonisolated struct EditUserResponse: Codable, Hashable, Sendable {
    public var success: Bool
    public var user: User
}
