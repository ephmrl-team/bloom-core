import Foundation

nonisolated enum ThumbHashDCT {
    typealias Channel = ThumbHashEncoderSupport.Channel
    typealias Plane = ThumbHashEncoderSupport.Plane
    typealias DCTContext = ThumbHashEncoderSupport.DCTContext

    static func encodeChannel(
        _ channel: [Double],
        width: Int,
        height: Int,
        grid: Plane
    ) -> Channel {
        let context = makeDCT(channel, width: width, height: height, grid: grid)
        var dcValue = 0.0
        var acValues = [Double]()
        var scale = 0.0
        for row in 0 ..< grid.height {
            var column = 0
            while column * grid.height < grid.width * (grid.height - row) {
                let value = coefficient(context, column: column, row: row)
                if column > 0 || row > 0 {
                    acValues.append(value)
                    scale = max(scale, abs(value))
                } else {
                    dcValue = value
                }
                column += 1
            }
        }
        return Channel(dcValue: dcValue, acValues: normalize(acValues, scale: scale), scale: scale)
    }

    private static func makeDCT(
        _ channel: [Double],
        width: Int,
        height: Int,
        grid: Plane
    ) -> DCTContext {
        let widthDouble = Double(width)
        let heightDouble = Double(height)
        let cosX = (0 ..< grid.width).map { column in
            (0 ..< width).map { xPosition in
                cos(Double.pi / widthDouble * Double(column) * (Double(xPosition) + 0.5))
            }
        }
        let cosY = (0 ..< grid.height).map { row in
            (0 ..< height).map { yPosition in
                cos(Double.pi / heightDouble * Double(row) * (Double(yPosition) + 0.5))
            }
        }
        return DCTContext(
            channel: channel,
            width: width,
            height: height,
            pixelCount: Double(width * height),
            cosX: cosX,
            cosY: cosY
        )
    }

    private static func coefficient(_ context: DCTContext, column: Int, row: Int) -> Double {
        let cosX = context.cosX[column]
        let cosY = context.cosY[row]
        var value = 0.0
        for yPosition in 0 ..< context.height {
            let rowOffset = yPosition * context.width
            let weightY = cosY[yPosition]
            for xPosition in 0 ..< context.width {
                value += context.channel[rowOffset + xPosition] * cosX[xPosition] * weightY
            }
        }
        return value / context.pixelCount
    }

    private static func normalize(_ acValues: [Double], scale: Double) -> [Double] {
        guard scale > 0 else { return acValues }
        return acValues.map { 0.5 + 0.5 / scale * $0 }
    }
}
