import Foundation

public nonisolated struct MediaAttachment: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var kind: String
    public var name: String
    public var mimeType: String
    public var size: Int64
    public var width: Int?
    public var height: Int?
    public var durationMs: Int64?
    public var thumbhash: String?
    public var waveform: Data?
    public var fileUrl: String
    public var encryptedSize: Int64
    public var chunkSize: Int

    public enum CodingKeys: String, CodingKey {
        case id
        case kind
        case name
        case mimeType = "mime_type"
        case size
        case width
        case height
        case durationMs = "duration_ms"
        case thumbhash
        case waveform
        case fileUrl = "file_url"
        case encryptedSize = "encrypted_size"
        case chunkSize = "chunk_size"
    }

    public init(
        id: String,
        kind: String,
        name: String,
        mimeType: String,
        size: Int64,
        width: Int? = nil,
        height: Int? = nil,
        durationMs: Int64? = nil,
        thumbhash: String? = nil,
        waveform: Data? = nil,
        fileUrl: String,
        encryptedSize: Int64,
        chunkSize: Int
    ) {
        self.id = id
        self.kind = kind
        self.name = name
        self.mimeType = mimeType
        self.size = size
        self.width = width
        self.height = height
        self.durationMs = durationMs
        self.thumbhash = thumbhash
        self.waveform = waveform
        self.fileUrl = fileUrl
        self.encryptedSize = encryptedSize
        self.chunkSize = chunkSize
    }
}
