import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeAttachment(_ data: Data) throws -> MediaAttachment {
        var reader = BloomRootProtoReader(data)
        return try decodeAttachment(&reader)
    }

    static func decodeDownloadResult(_ data: Data) throws -> MediaDownloadResult {
        var reader = BloomRootProtoReader(data)
        var path = ""
        var size: Int64 = 0
        var cached = false
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): path = try reader.readString()
            case (2, 0): size = try reader.readInt64()
            case (3, 0): cached = try reader.readBool()
            default: try reader.skipField(field)
            }
        }
        return MediaDownloadResult(path: path, size: size, cached: cached)
    }

    static func decodeQuota(_ data: Data) throws -> MediaQuota {
        var reader = BloomRootProtoReader(data)
        var total = MediaQuota.Period(limit: 0, used: 0, reserved: 0, remaining: 0)
        var pending = 0
        var maxFileSize: Int64 = 0
        var maxBlobSize: Int64 = 0
        var maxPending = 0
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2):
                var sub = try reader.readMessage()
                total = try decodeQuotaPeriod(&sub)
            case (2, 0): pending = Int(try reader.readInt64())
            case (3, 0): maxFileSize = try reader.readInt64()
            case (4, 0): maxBlobSize = try reader.readInt64()
            case (5, 0): maxPending = Int(try reader.readInt64())
            default: try reader.skipField(field)
            }
        }
        return MediaQuota(
            total: total,
            pending: pending,
            maxFileSize: maxFileSize,
            maxBlobSize: maxBlobSize,
            maxPending: maxPending
        )
    }

    static func decodeQuotaPeriod(_ reader: inout BloomRootProtoReader) throws -> MediaQuota.Period {
        var limit: Int64 = 0
        var used: Int64 = 0
        var reserved: Int64 = 0
        var remaining: Int64 = 0
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): limit = try reader.readInt64()
            case (2, 0): used = try reader.readInt64()
            case (3, 0): reserved = try reader.readInt64()
            case (4, 0): remaining = try reader.readInt64()
            default: try reader.skipField(field)
            }
        }
        return MediaQuota.Period(limit: limit, used: used, reserved: reserved, remaining: remaining)
    }

    static func decodeMediaFileList(_ data: Data) throws -> MediaFileList {
        var reader = BloomRootProtoReader(data)
        var items: [MediaFile] = []
        var nextCursor: Int64?
        var hasMore = false
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2):
                var sub = try reader.readMessage()
                items.append(try decodeMediaFile(&sub))
            case (2, 0):
                let value = try reader.readInt64()
                nextCursor = value == 0 ? nil : value
            case (3, 0): hasMore = try reader.readBool()
            default: try reader.skipField(field)
            }
        }
        return MediaFileList(items: items, nextCursor: nextCursor, hasMore: hasMore)
    }

    static func decodeMediaFile(_ reader: inout BloomRootProtoReader) throws -> MediaFile {
        var id: Int64 = 0
        var key: String?
        var fileURL = ""
        var size: Int64 = 0
        var meta: String?
        var attachment: MediaAttachment?
        var createdAt = Date.distantPast
        var confirmedAt: Date?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): id = try reader.readInt64()
            case (2, 2):
                let value = try reader.readString()
                key = value.isEmpty ? nil : value
            case (3, 2): fileURL = try reader.readString()
            case (4, 0): size = try reader.readInt64()
            case (5, 2):
                let value = try reader.readString()
                meta = value.isEmpty ? nil : value
            case (6, 2):
                var sub = try reader.readMessage()
                attachment = try decodeAttachment(&sub)
            case (7, 2):
                var sub = try reader.readMessage()
                createdAt = try timestamp(&sub)
            case (8, 2):
                var sub = try reader.readMessage()
                confirmedAt = try timestamp(&sub)
            default: try reader.skipField(field)
            }
        }
        return MediaFile(
            id: id,
            key: key,
            fileUrl: fileURL,
            size: size,
            meta: meta,
            attachment: attachment,
            createdAt: createdAt,
            confirmedAt: confirmedAt
        )
    }
}
