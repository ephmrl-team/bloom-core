import Foundation

public nonisolated struct BloomRootMemory: Decodable, Equatable, Sendable {
    public var heapAlloc: UInt64
    public var heapInuse: UInt64
    public var heapIdle: UInt64
    public var heapReleased: UInt64
    public var heapSys: UInt64
    public var stackInuse: UInt64
    public var stackSys: UInt64
    public var mspanInuse: UInt64
    public var mcacheInuse: UInt64
    public var buckHashSys: UInt64
    public var gcSys: UInt64
    public var otherSys: UInt64
    public var sys: UInt64

    public static let zero = BloomRootMemory(
        heapAlloc: 0,
        heapInuse: 0,
        heapIdle: 0,
        heapReleased: 0,
        heapSys: 0,
        stackInuse: 0,
        stackSys: 0,
        mspanInuse: 0,
        mcacheInuse: 0,
        buckHashSys: 0,
        gcSys: 0,
        otherSys: 0,
        sys: 0
    )
}
