import Foundation

public nonisolated struct MediaFile: Codable, Identifiable, Hashable, Sendable {
    public var id: Int64
    public var key: String?
    public var fileUrl: String
    public var size: Int64
    public var meta: String?
    public var attachment: MediaAttachment?
    public var createdAt: Date
    public var confirmedAt: Date?

    public enum CodingKeys: String, CodingKey {
        case id
        case key
        case fileUrl = "file_url"
        case size
        case meta
        case attachment
        case createdAt = "created_at"
        case confirmedAt = "confirmed_at"
    }
}
