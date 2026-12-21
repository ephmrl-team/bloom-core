import Foundation

private typealias DecodeHeader = ThumbHashDecodeSupport.Header
private typealias DecodeChannels = ThumbHashDecodeSupport.Channels
private typealias DecodeBitReader = ThumbHashDecodeSupport.BitReader
private typealias DecodeRenderContext = ThumbHashDecodeSupport.RenderContext

public extension ThumbHash {
    static func decode(
        _ data: Data,
        baseSize: Int = 32,
        saturationBoost: Double = 1.25
    ) -> Image? {
        let bytes = [UInt8](data)
        guard bytes.count >= 5, bytes.count <= 25, baseSize > 0,
              let header = parseHeader(bytes: bytes, saturationBoost: saturationBoost),
              let channels = parseChannels(bytes: bytes, header: header)
        else {
            return nil
        }
        return render(header: header, channels: channels, baseSize: baseSize)
    }
}

private extension ThumbHash {
    static func parseHeader(bytes: [UInt8], saturationBoost: Double) -> DecodeHeader? {
        let header24 = Int(bytes[0]) | Int(bytes[1]) << 8 | Int(bytes[2]) << 16
        let header16 = Int(bytes[3]) | Int(bytes[4]) << 8
        let hasAlpha = (header24 >> 23) != 0
        let luma = lumaDimensions(header16: header16, hasAlpha: hasAlpha)
        guard let alpha = alphaValues(bytes: bytes, hasAlpha: hasAlpha) else { return nil }
        return DecodeHeader(
            lDC: Double(header24 & 63) / 63.0,
            pDC: Double((header24 >> 6) & 63) / 31.5 - 1.0,
            qDC: Double((header24 >> 12) & 63) / 31.5 - 1.0,
            lScale: Double((header24 >> 18) & 31) / 31.0,
            pScale: Double((header16 >> 3) & 63) / 63.0 * saturationBoost,
            qScale: Double((header16 >> 9) & 63) / 63.0 * saturationBoost,
            aDC: alpha.dc,
            aScale: alpha.scale,
            hasAlpha: hasAlpha,
            lumaX: luma.x,
            lumaY: luma.y,
            start: hasAlpha ? 6 : 5
        )
    }

    static func lumaDimensions(header16: Int, hasAlpha: Bool) -> (x: Int, y: Int) {
        let lumaCount = header16 & 7
        let isLandscape = (header16 >> 15) != 0
        if isLandscape {
            return (hasAlpha ? 5 : 7, max(3, lumaCount))
        }
        return (max(3, lumaCount), hasAlpha ? 5 : 7)
    }

    static func alphaValues(
        bytes: [UInt8],
        hasAlpha: Bool
    ) -> (dc: Double, scale: Double)? {
        guard hasAlpha else { return (1.0, 0.0) }
        guard bytes.count >= 6 else { return nil }
        return (Double(bytes[5] & 15) / 15.0, Double(bytes[5] >> 4) / 15.0)
    }

    static func parseChannels(
        bytes: [UInt8],
        header: DecodeHeader
    ) -> DecodeChannels? {
        var reader = DecodeBitReader(bytes: bytes, start: header.start)
        guard let luma = reader.decode(sizeX: header.lumaX, sizeY: header.lumaY, scale: header.lScale),
              let pChannel = reader.decode(sizeX: 3, sizeY: 3, scale: header.pScale),
              let qChannel = reader.decode(sizeX: 3, sizeY: 3, scale: header.qScale)
        else {
            return nil
        }
        let alpha: [Double]
        if header.hasAlpha {
            guard let decoded = reader.decode(sizeX: 5, sizeY: 5, scale: header.aScale) else {
                return nil
            }
            alpha = decoded
        } else {
            alpha = []
        }
        return DecodeChannels(
            luma: luma,
            pChannel: pChannel,
            qChannel: qChannel,
            alpha: alpha
        )
    }

    static func render(
        header: DecodeHeader,
        channels: DecodeChannels,
        baseSize: Int
    ) -> Image? {
        let size = outputSize(header: header, baseSize: baseSize)
        guard size.width > 0, size.height > 0 else { return nil }
        let context = DecodeRenderContext(
            header: header,
            channels: channels,
            width: size.width,
            height: size.height
        )
        var rgba = [UInt8](repeating: 0, count: size.width * size.height * 4)
        var offset = 0
        for row in 0 ..< size.height {
            for column in 0 ..< size.width {
                let pixel = context.pixel(column: column, row: row)
                rgba[offset] = pixel.red
                rgba[offset + 1] = pixel.green
                rgba[offset + 2] = pixel.blue
                rgba[offset + 3] = pixel.alpha
                offset += 4
            }
        }
        return Image(rgba: rgba, width: size.width, height: size.height)
    }

    static func outputSize(header: DecodeHeader, baseSize: Int) -> (width: Int, height: Int) {
        let ratio = Double(header.lumaX) / Double(header.lumaY)
        if ratio > 1 {
            return (baseSize, Int((Double(baseSize) / ratio).rounded()))
        }
        return (Int((Double(baseSize) * ratio).rounded()), baseSize)
    }
}
