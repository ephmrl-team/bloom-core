import Foundation

public nonisolated struct EditRequest: Sendable {
    public var username: String
    public var hasUsername: Bool
    public var displayName: String
    public var hasDisplayName: Bool
    public var description: String
    public var hasDescription: Bool
}
