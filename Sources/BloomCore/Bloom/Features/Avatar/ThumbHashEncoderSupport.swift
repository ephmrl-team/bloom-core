import Foundation

nonisolated enum ThumbHashEncoderSupport {
    struct Channel {
        let dcValue: Double
        let acValues: [Double]
        let scale: Double
    }

    struct Plane {
        let width: Int
        let height: Int
    }

    struct Channels {
        let luma: [Double]
        let pChannel: [Double]
        let qChannel: [Double]
        let alpha: [Double]
    }

    struct Averages {
        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double
    }

    struct EncodedChannels {
        let luma: Channel
        let pChannel: Channel
        let qChannel: Channel
        let alpha: Channel
        let hasAlpha: Bool
        let landscape: Bool
        let grid: Plane
    }

    struct DCTContext {
        let channel: [Double]
        let width: Int
        let height: Int
        let pixelCount: Double
        let cosX: [[Double]]
        let cosY: [[Double]]
    }
}
