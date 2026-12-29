import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeAttachment(_ reader: inout BloomRootProtoReader) throws -> MediaAttachment {
        var id = ""
        var kind = ""
        var name = ""
        var mimeType = ""
        var size: Int64 = 0
        var width: Int?
        var height: Int?
        var durationMs: Int64?
        var thumbhash: String?
        var waveform: Data?
        var fileURL = ""
        var encryptedSize: Int64 = 0
        var chunkSize = 0

        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): id = try reader.readString()
            case (2, 2): kind = try reader.readString()
            case (3, 2): name = try reader.readString()
            case (4, 2): mimeType = try reader.readString()
            case (5, 0): size = try reader.readInt64()
            case (6, 0):
                let value = Int(try reader.readInt64())
                width = value == 0 ? nil : value
            case (7, 0):
                let value = Int(try reader.readInt64())
                height = value == 0 ? nil : value
            case (8, 0):
                let value = try reader.readInt64()
                durationMs = value == 0 ? nil : value
            case (9, 2):
                let value = try reader.readString()
                thumbhash = value.isEmpty ? nil : value
            case (10, 2): waveform = try reader.readBytes()
            case (11, 2): fileURL = try reader.readString()
            case (12, 0): encryptedSize = try reader.readInt64()
            case (13, 0): chunkSize = Int(try reader.readInt64())
            default: try reader.skipField(field)
            }
        }

        return MediaAttachment(
            id: id,
            kind: kind,
            name: name,
            mimeType: mimeType,
            size: size,
            width: width,
            height: height,
            durationMs: durationMs,
            thumbhash: thumbhash,
            waveform: waveform,
            fileUrl: fileURL,
            encryptedSize: encryptedSize,
            chunkSize: chunkSize
        )
    }

    static func decodeLinkPreview(_ reader: inout BloomRootProtoReader) throws -> LinkPreview {
        var url = ""
        var title: String?
        var description: String?
        var siteName: String?
        var image: MediaAttachment?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): url = try reader.readString()
            case (2, 2):
                let value = try reader.readString()
                title = value.isEmpty ? nil : value
            case (3, 2):
                let value = try reader.readString()
                description = value.isEmpty ? nil : value
            case (4, 2):
                let value = try reader.readString()
                siteName = value.isEmpty ? nil : value
            case (5, 2):
                var sub = try reader.readMessage()
                image = try decodeAttachment(&sub)
            default: try reader.skipField(field)
            }
        }
        return LinkPreview(url: url, title: title, description: description, siteName: siteName, image: image)
    }
}
