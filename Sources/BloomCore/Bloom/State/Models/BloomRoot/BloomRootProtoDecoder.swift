import Foundation

nonisolated enum BloomRootProtoDecoder {
    static func timestamp(_ reader: inout BloomRootProtoReader) throws -> Date {
        var seconds: Int64 = 0
        var nanos: Int32 = 0
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0):
                seconds = try reader.readInt64()
            case (2, 0):
                nanos = Int32(truncatingIfNeeded: try reader.readVarint())
            default:
                try reader.skipField(field)
            }
        }
        return Date(timeIntervalSince1970: Double(seconds) + Double(nanos) / 1_000_000_000)
    }

    static func date(_ reader: inout BloomRootProtoReader) throws -> Date {
        try timestamp(&reader)
    }
}
