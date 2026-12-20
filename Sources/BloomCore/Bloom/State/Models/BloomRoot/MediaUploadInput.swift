import Foundation

public nonisolated struct MediaUploadInput: Codable, Hashable, Sendable {
    public var path: String
    public var name: String?
    public var mimeType: String?
    public var kind: String?
    public var width: Int?
    public var height: Int?
    public var durationMs: Int64?
    public var thumbhash: String?
    public var thumbnailData: Data?
    public var waveform: Data?

    public enum CodingKeys: String, CodingKey {
        case path
        case name
        case mimeType = "mime_type"
        case kind
        case width
        case height
        case durationMs = "duration_ms"
        case thumbhash
        case thumbnailData = "thumbnail_data"
        case waveform
    }

    public init(
        path: String,
        name: String? = nil,
        mimeType: String? = nil,
        kind: String? = nil,
        width: Int? = nil,
        height: Int? = nil,
        durationMs: Int64? = nil,
        thumbhash: String? = nil,
        thumbnailData: Data? = nil,
        waveform: Data? = nil
    ) {
        self.path = path
        self.name = name
        self.mimeType = mimeType
        self.kind = kind
        self.width = width
        self.height = height
        self.durationMs = durationMs
        self.thumbhash = thumbhash
        self.thumbnailData = thumbnailData
        self.waveform = waveform
    }
}
