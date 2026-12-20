import Foundation

public nonisolated struct MediaDownloadResult: Codable, Hashable, Sendable {
    public var path: String
    public var size: Int64
    public var cached: Bool

    public init(path: String, size: Int64, cached: Bool) {
        self.path = path
        self.size = size
        self.cached = cached
    }
}
