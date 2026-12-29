import Foundation

nonisolated struct BloomRootProtoReader {
    struct Field {
        let number: Int
        let wireType: Int
    }

    private let bytes: [UInt8]
    private var index: Int

    init(_ data: Data) {
        bytes = Array(data)
        index = 0
    }

    var isAtEnd: Bool {
        index >= bytes.count
    }

    mutating func nextField() throws -> Field? {
        guard !isAtEnd else { return nil }
        let tag = try readVarint()
        let number = Int(tag >> 3)
        guard number > 0 else { throw BloomRootProtoError.malformed }
        return Field(number: number, wireType: Int(tag & 0x7))
    }

    mutating func readVarint() throws -> UInt64 {
        var result: UInt64 = 0
        for shift in stride(from: 0, through: 63, by: 7) {
            guard index < bytes.count else { throw BloomRootProtoError.malformed }
            let byte = bytes[index]
            index += 1
            let chunk = UInt64(byte & 0x7f)
            if shift == 63, chunk > 1 { throw BloomRootProtoError.malformed }
            result |= chunk << UInt64(shift)
            if byte & 0x80 == 0 {
                return result
            }
        }
        throw BloomRootProtoError.malformed
    }

    mutating func readInt64() throws -> Int64 {
        Int64(bitPattern: try readVarint())
    }

    mutating func readBool() throws -> Bool {
        try readVarint() != 0
    }

    mutating func readBytes() throws -> Data {
        let length = try readLength()
        let data = Data(bytes[index..<(index + length)])
        index += length
        return data
    }

    mutating func readString() throws -> String {
        let data = try readBytes()
        return String(decoding: data, as: UTF8.self)
    }

    mutating func readMessage() throws -> BloomRootProtoReader {
        BloomRootProtoReader(try readBytes())
    }

    mutating func readInt64Values(_ field: Field) throws -> [Int64] {
        switch field.wireType {
        case 0:
            return [try readInt64()]
        case 2:
            var sub = try readMessage()
            var values: [Int64] = []
            while !sub.isAtEnd {
                values.append(try sub.readInt64())
            }
            return values
        default:
            throw BloomRootProtoError.malformed
        }
    }

    mutating func skipField(_ field: Field) throws {
        switch field.wireType {
        case 0:
            _ = try readVarint()
        case 1:
            try advance(8)
        case 2:
            try advance(try readLength())
        case 5:
            try advance(4)
        default:
            throw BloomRootProtoError.malformed
        }
    }

    private mutating func readLength() throws -> Int {
        let raw = try readVarint()
        guard raw <= UInt64(Int.max) else { throw BloomRootProtoError.malformed }
        let length = Int(raw)
        guard length <= bytes.count - index else { throw BloomRootProtoError.malformed }
        return length
    }

    private mutating func advance(_ count: Int) throws {
        guard count >= 0, count <= bytes.count - index else { throw BloomRootProtoError.malformed }
        index += count
    }
}
