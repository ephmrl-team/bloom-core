import Foundation

public nonisolated struct MediaFileList: Codable, Hashable, Sendable {
    public var items: [MediaFile]
    public var nextCursor: Int64?
    public var hasMore: Bool

    public enum CodingKeys: String, CodingKey {
        case items
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }

    public init(items: [MediaFile] = [], nextCursor: Int64? = nil, hasMore: Bool = false) {
        self.items = items
        self.nextCursor = nextCursor
        self.hasMore = hasMore
    }
}
