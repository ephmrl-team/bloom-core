import Foundation

/// Pure Swift ThumbHash codec compatible with the server's Go implementation.
public nonisolated enum ThumbHash {
    public struct Image: Sendable {
        public let rgba: [UInt8]
        public let width: Int
        public let height: Int
    }

    public static func encode(rgba: [UInt8], width: Int, height: Int) -> Data? {
        ThumbHashEncoder.encode(rgba: rgba, width: width, height: height)
    }
}
