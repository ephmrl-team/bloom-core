import Foundation

public nonisolated struct MediaProgressEvent: Codable, Hashable, Sendable {
    public static let uploadType = "upload"

    public var type: String
    public var fileID: String
    public var received: Int64
    public var total: Int64

    public var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(received) / Double(total)))
    }
}
