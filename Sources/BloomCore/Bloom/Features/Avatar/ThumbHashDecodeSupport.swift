import Foundation

nonisolated enum ThumbHashDecodeSupport {
    struct Header {
        let lDC: Double
        let pDC: Double
        let qDC: Double
        let lScale: Double
        let pScale: Double
        let qScale: Double
        let aDC: Double
        let aScale: Double
        let hasAlpha: Bool
        let lumaX: Int
        let lumaY: Int
        let start: Int
    }

    struct Channels {
        let luma: [Double]
        let pChannel: [Double]
        let qChannel: [Double]
        let alpha: [Double]
    }

    struct ChannelGrid {
        let sizeX: Int
        let sizeY: Int
        let cosX: [Double]
        let cosY: [Double]

        func value(dcTerm: Double, coefficients: [Double]) -> Double {
            var result = dcTerm
            var index = 0
            for row in 0 ..< sizeY {
                var column = row == 0 ? 1 : 0
                let weightY = cosY[row] * 2
                while column * sizeY < sizeX * (sizeY - row) {
                    result += coefficients[index] * cosX[column] * weightY
                    index += 1
                    column += 1
                }
            }
            return result
        }
    }

    struct BitReader {
        let bytes: [UInt8]
        let start: Int
        var bitIndex = 0

        mutating func decode(sizeX: Int, sizeY: Int, scale: Double) -> [Double]? {
            var result = [Double]()
            for row in 0 ..< sizeY {
                var column = row == 0 ? 1 : 0
                while column * sizeY < sizeX * (sizeY - row) {
                    let byteIndex = start + bitIndex / 2
                    guard byteIndex < bytes.count else { return nil }
                    let nibble = (bytes[byteIndex] >> UInt8((bitIndex & 1) * 4)) & 15
                    result.append((Double(nibble) / 7.5 - 1.0) * scale)
                    bitIndex += 1
                    column += 1
                }
            }
            return result
        }
    }

    struct RGBA {
        let red: UInt8
        let green: UInt8
        let blue: UInt8
        let alpha: UInt8
    }

    struct RenderContext {
        let header: Header
        let channels: Channels
        let width: Int
        let height: Int

        func pixel(column: Int, row: Int) -> RGBA {
            let luma = grid(sizeX: header.lumaX, sizeY: header.lumaY, column: column, row: row)
                .value(dcTerm: header.lDC, coefficients: channels.luma)
            let pValue = grid(sizeX: 3, sizeY: 3, column: column, row: row)
                .value(dcTerm: header.pDC, coefficients: channels.pChannel)
            let qValue = grid(sizeX: 3, sizeY: 3, column: column, row: row)
                .value(dcTerm: header.qDC, coefficients: channels.qChannel)
            let alphaValue = header.hasAlpha
                ? grid(sizeX: 5, sizeY: 5, column: column, row: row)
                .value(dcTerm: header.aDC, coefficients: channels.alpha)
                : 1.0
            return makeRGBA(luma: luma, pValue: pValue, qValue: qValue, alpha: alphaValue)
        }

        private func grid(
            sizeX: Int,
            sizeY: Int,
            column: Int,
            row: Int
        ) -> ChannelGrid {
            ChannelGrid(
                sizeX: sizeX,
                sizeY: sizeY,
                cosX: cosines(count: sizeX, coordinate: column, total: width),
                cosY: cosines(count: sizeY, coordinate: row, total: height)
            )
        }

        private func cosines(count: Int, coordinate: Int, total: Int) -> [Double] {
            (0 ..< count).map { index in
                cos(Double.pi / Double(total) * (Double(coordinate) + 0.5) * Double(index))
            }
        }

        private func makeRGBA(
            luma: Double,
            pValue: Double,
            qValue: Double,
            alpha: Double
        ) -> RGBA {
            let blue = luma - 2.0 / 3.0 * pValue
            let red = (3.0 * luma - blue + qValue) / 2.0
            let green = red - qValue
            let clampedAlpha = max(0.0, min(1.0, alpha))
            return RGBA(
                red: UInt8(max(0.0, min(1.0, red)) * 255.0 * clampedAlpha),
                green: UInt8(max(0.0, min(1.0, green)) * 255.0 * clampedAlpha),
                blue: UInt8(max(0.0, min(1.0, blue)) * 255.0 * clampedAlpha),
                alpha: UInt8(clampedAlpha * 255.0)
            )
        }
    }
}
