import Foundation

nonisolated struct BloomRootProtoWriter {
    private var bytes: [UInt8] = []

    mutating func writeString(_ number: Int, _ value: String) {
        guard !value.isEmpty else { return }
        writeTag(number, wireType: 2)
        writeLengthPrefixed(Array(value.utf8))
    }

    mutating func writeBytes(_ number: Int, _ value: Data) {
        guard !value.isEmpty else { return }
        writeTag(number, wireType: 2)
        writeLengthPrefixed(Array(value))
    }

    mutating func writeMessage(_ number: Int, _ body: [UInt8]) {
        guard !body.isEmpty else { return }
        writeTag(number, wireType: 2)
        writeLengthPrefixed(body)
    }

    mutating func writeInt64(_ number: Int, _ value: Int64) {
        guard value != 0 else { return }
        writeTag(number, wireType: 0)
        writeVarint(UInt64(bitPattern: value))
    }

    mutating func writeBool(_ number: Int, _ value: Bool) {
        guard value else { return }
        writeTag(number, wireType: 0)
        writeVarint(1)
    }

    mutating func writeOptionalString(_ number: Int, _ value: String?) {
        guard let value else { return }
        writeTag(number, wireType: 2)
        writeLengthPrefixed(Array(value.utf8))
    }

    mutating func writeTimestamp(_ number: Int, _ date: Date) {
        let interval = date.timeIntervalSince1970
        let seconds = Int64(interval.rounded(.down))
        let nanos = Int32(((interval - Double(seconds)) * 1_000_000_000).rounded())
        var inner = BloomRootProtoWriter()
        inner.writeInt64(1, seconds)
        inner.writeInt64(2, Int64(nanos))
        writeMessage(number, inner.finishBytes())
    }

    mutating func writePackedInt64(_ number: Int, _ values: [Int64]) {
        guard !values.isEmpty else { return }
        var inner = BloomRootProtoWriter()
        for value in values {
            inner.writeVarint(UInt64(bitPattern: value))
        }
        writeMessage(number, inner.finishBytes())
    }

    func finish() -> Data {
        Data(bytes)
    }

    func finishBytes() -> [UInt8] {
        bytes
    }

    private mutating func writeTag(_ number: Int, wireType: Int) {
        writeVarint(UInt64(number << 3 | wireType))
    }

    private mutating func writeLengthPrefixed(_ body: [UInt8]) {
        writeVarint(UInt64(body.count))
        bytes.append(contentsOf: body)
    }

    private mutating func writeVarint(_ value: UInt64) {
        var remaining = value
        while true {
            var byte = UInt8(remaining & 0x7f)
            remaining >>= 7
            if remaining != 0 {
                byte |= 0x80
            }
            bytes.append(byte)
            if remaining == 0 {
                return
            }
        }
    }
}
