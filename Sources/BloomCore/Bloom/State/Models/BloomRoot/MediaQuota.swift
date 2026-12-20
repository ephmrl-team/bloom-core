import Foundation

public nonisolated struct MediaQuota: Codable, Hashable, Sendable {
    public nonisolated struct Period: Codable, Hashable, Sendable {
        public var limit: Int64
        public var used: Int64
        public var reserved: Int64
        public var remaining: Int64
    }

    public var total: Period
    public var pending: Int
    public var maxFileSize: Int64
    public var maxBlobSize: Int64
    public var maxPending: Int

    public enum CodingKeys: String, CodingKey {
        case total
        case pending
        case maxFileSize = "max_file_size"
        case maxBlobSize = "max_blob_size"
        case maxPending = "max_pending"
    }
}
