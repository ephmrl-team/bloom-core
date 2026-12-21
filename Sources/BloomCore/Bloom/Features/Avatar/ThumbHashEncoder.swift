import Foundation

nonisolated enum ThumbHashEncoder {
    typealias Channel = ThumbHashEncoderSupport.Channel
    typealias Plane = ThumbHashEncoderSupport.Plane
    typealias Channels = ThumbHashEncoderSupport.Channels
    typealias Averages = ThumbHashEncoderSupport.Averages
    typealias EncodedChannels = ThumbHashEncoderSupport.EncodedChannels

    static func encode(rgba: [UInt8], width: Int, height: Int) -> Data? {
        let pixelCount = width * height
        guard width > 0, height > 0, rgba.count >= pixelCount * 4 else { return nil }
        let averages = averages(rgba: rgba, pixelCount: pixelCount)
        let hasAlpha = averages.alpha < Double(pixelCount)
        let channels = channels(rgba: rgba, pixelCount: pixelCount, averages: averages)
        let encoded = encodeChannels(channels, width: width, height: height, hasAlpha: hasAlpha)
        return pack(encoded)
    }

    private static func encodeChannels(
        _ channels: Channels,
        width: Int,
        height: Int,
        hasAlpha: Bool
    ) -> EncodedChannels {
        let grid = gridSize(width: width, height: height, limit: hasAlpha ? 5.0 : 7.0)
        let luma = ThumbHashDCT.encodeChannel(
            channels.luma,
            width: width,
            height: height,
            grid: lumaGrid(grid)
        )
        let alpha = hasAlpha
            ? ThumbHashDCT.encodeChannel(
                channels.alpha,
                width: width,
                height: height,
                grid: Plane(width: 5, height: 5)
            )
            : Channel(dcValue: 0, acValues: [], scale: 0)
        return EncodedChannels(
            luma: luma,
            pChannel: colorChannel(channels.pChannel, width: width, height: height),
            qChannel: colorChannel(channels.qChannel, width: width, height: height),
            alpha: alpha,
            hasAlpha: hasAlpha,
            landscape: width > height,
            grid: grid
        )
    }

    private static func colorChannel(
        _ channel: [Double],
        width: Int,
        height: Int
    ) -> Channel {
        ThumbHashDCT.encodeChannel(
            channel,
            width: width,
            height: height,
            grid: Plane(width: 3, height: 3)
        )
    }

    private static func lumaGrid(_ grid: Plane) -> Plane {
        Plane(width: max(grid.width, 3), height: max(grid.height, 3))
    }

    private static func averages(rgba: [UInt8], pixelCount: Int) -> Averages {
        var red = 0.0
        var green = 0.0
        var blue = 0.0
        var alphaSum = 0.0
        for index in 0 ..< pixelCount {
            let offset = index * 4
            let alpha = Double(rgba[offset + 3]) / 255.0
            red += alpha / 255.0 * Double(rgba[offset])
            green += alpha / 255.0 * Double(rgba[offset + 1])
            blue += alpha / 255.0 * Double(rgba[offset + 2])
            alphaSum += alpha
        }
        if alphaSum > 0 {
            red /= alphaSum
            green /= alphaSum
            blue /= alphaSum
        }
        return Averages(red: red, green: green, blue: blue, alpha: alphaSum)
    }

    private static func gridSize(width: Int, height: Int, limit: Double) -> Plane {
        let widthDouble = Double(width)
        let heightDouble = Double(height)
        let maxSide = max(widthDouble, heightDouble)
        return Plane(
            width: max(1, Int((limit * widthDouble / maxSide).rounded())),
            height: max(1, Int((limit * heightDouble / maxSide).rounded()))
        )
    }

    private static func channels(rgba: [UInt8], pixelCount: Int, averages: Averages) -> Channels {
        var luma = [Double](repeating: 0, count: pixelCount)
        var pChannel = [Double](repeating: 0, count: pixelCount)
        var qChannel = [Double](repeating: 0, count: pixelCount)
        var alphaChannel = [Double](repeating: 0, count: pixelCount)
        for index in 0 ..< pixelCount {
            let offset = index * 4
            let alpha = Double(rgba[offset + 3]) / 255.0
            let red = averages.red * (1 - alpha) + alpha / 255.0 * Double(rgba[offset])
            let green = averages.green * (1 - alpha) + alpha / 255.0 * Double(rgba[offset + 1])
            let blue = averages.blue * (1 - alpha) + alpha / 255.0 * Double(rgba[offset + 2])
            luma[index] = (red + green + blue) / 3
            pChannel[index] = (red + green) / 2 - blue
            qChannel[index] = red - green
            alphaChannel[index] = alpha
        }
        return Channels(luma: luma, pChannel: pChannel, qChannel: qChannel, alpha: alphaChannel)
    }

    private static func pack(_ encoded: EncodedChannels) -> Data {
        let channels = encoded.hasAlpha
            ? [encoded.luma.acValues, encoded.pChannel.acValues, encoded.qChannel.acValues, encoded.alpha.acValues]
            : [encoded.luma.acValues, encoded.pChannel.acValues, encoded.qChannel.acValues]
        let acCount = channels.reduce(0) { $0 + $1.count }
        let size = 5 + (encoded.hasAlpha ? 1 : 0) + (acCount + 1) / 2
        var hash = [UInt8](repeating: 0, count: size)
        writeHeaders(encoded, into: &hash)
        writeAC(channels, start: encoded.hasAlpha ? 6 : 5, into: &hash)
        return Data(hash)
    }

    private static func writeHeaders(_ encoded: EncodedChannels, into hash: inout [UInt8]) {
        writeHeader24(encoded, into: &hash)
        writeHeader16(encoded, into: &hash)
        if encoded.hasAlpha {
            writeAlphaHeader(encoded, into: &hash)
        }
    }

    private static func writeHeader24(_ encoded: EncodedChannels, into hash: inout [UInt8]) {
        var header24 = Int((63.0 * encoded.luma.dcValue).rounded())
        header24 |= Int((31.5 + 31.5 * encoded.pChannel.dcValue).rounded()) << 6
        header24 |= Int((31.5 + 31.5 * encoded.qChannel.dcValue).rounded()) << 12
        header24 |= Int((31.0 * encoded.luma.scale).rounded()) << 18
        if encoded.hasAlpha {
            header24 |= 1 << 23
        }
        hash[0] = UInt8(truncatingIfNeeded: header24)
        hash[1] = UInt8(truncatingIfNeeded: header24 >> 8)
        hash[2] = UInt8(truncatingIfNeeded: header24 >> 16)
    }

    private static func writeHeader16(_ encoded: EncodedChannels, into hash: inout [UInt8]) {
        var header16 = encoded.landscape ? encoded.grid.height : encoded.grid.width
        header16 |= Int((63.0 * encoded.pChannel.scale).rounded()) << 3
        header16 |= Int((63.0 * encoded.qChannel.scale).rounded()) << 9
        if encoded.landscape {
            header16 |= 1 << 15
        }
        hash[3] = UInt8(truncatingIfNeeded: header16)
        hash[4] = UInt8(truncatingIfNeeded: header16 >> 8)
    }

    private static func writeAlphaHeader(_ encoded: EncodedChannels, into hash: inout [UInt8]) {
        let alphaHeader = Int((15.0 * encoded.alpha.dcValue).rounded())
            | (Int((15.0 * encoded.alpha.scale).rounded()) << 4)
        hash[5] = UInt8(alphaHeader & 0xFF)
    }

    private static func writeAC(_ channels: [[Double]], start: Int, into hash: inout [UInt8]) {
        var bitIndex = 0
        for channel in channels {
            for value in channel {
                let nibble = UInt8((15.0 * value).rounded())
                hash[start + bitIndex / 2] |= nibble << UInt8((bitIndex & 1) * 4)
                bitIndex += 1
            }
        }
    }
}
