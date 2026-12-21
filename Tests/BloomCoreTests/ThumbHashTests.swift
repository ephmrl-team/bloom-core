@testable import BloomCore
import Foundation
import Testing

@Suite("ThumbHash")
struct ThumbHashTests {
    @Test("Encodes and decodes a solid opaque image")
    func roundTripOpaque() throws {
        let width = 16
        let height = 16
        var rgba = [UInt8]()
        for _ in 0 ..< (width * height) {
            rgba.append(contentsOf: [220, 80, 40, 255])
        }
        let data = try #require(ThumbHash.encode(rgba: rgba, width: width, height: height))
        #expect((5 ... 25).contains(data.count))

        let image = try #require(ThumbHash.decode(data, baseSize: 16))
        #expect(image.width == 16)
        #expect(image.height == 16)
        let red = image.rgba[0]
        let green = image.rgba[1]
        let blue = image.rgba[2]
        let alpha = image.rgba[3]
        #expect(abs(Int(red) - 220) < 25)
        #expect(abs(Int(green) - 80) < 25)
        #expect(abs(Int(blue) - 40) < 25)
        #expect(alpha == 255)
    }

    @Test("Matches the Go reference encoding")
    func matchesReference() throws {
        var rgba = [UInt8]()
        for row in 0 ..< 4 {
            for column in 0 ..< 4 {
                rgba.append(contentsOf: [UInt8(column * 50), UInt8(row * 50), 90, 255])
            }
        }
        let data = try #require(ThumbHash.encode(rgba: rgba, width: 4, height: 4))
        #expect((5 ... 25).contains(data.count))
        let reference = try #require(Data(base64Encoded: "lAcKLxRwd3hwiHiHh3iIeIiIBwiIgI8I"))
        let encoded = try #require(ThumbHash.decode(data, baseSize: 4))
        let expected = try #require(ThumbHash.decode(reference, baseSize: 4))
        for index in 0 ..< encoded.rgba.count {
            let difference = abs(Int(encoded.rgba[index]) - Int(expected.rgba[index]))
            #expect(difference <= 32)
        }
    }

    @Test("Keeps alpha in the hash")
    func roundTripAlpha() throws {
        let width = 8
        let height = 8
        var rgba = [UInt8]()
        for index in 0 ..< (width * height) {
            let alpha: UInt8 = index % 2 == 0 ? 255 : 0
            rgba.append(contentsOf: [40, 180, 220, alpha])
        }
        let data = try #require(ThumbHash.encode(rgba: rgba, width: width, height: height))
        let image = try #require(ThumbHash.decode(data, baseSize: 8))
        #expect(image.rgba[3] > 180)
        #expect(image.rgba[(image.width + 1) * 4 + 3] < 180)
    }

    @Test("Rejects malformed hashes")
    func rejectsInvalid() {
        #expect(ThumbHash.decode(Data([1, 2, 3])) == nil)
        #expect(ThumbHash.decode(Data(repeating: 0, count: 26)) == nil)
        #expect(ThumbHash.decode(Data([0, 0, 0, 0, 0])) == nil)
    }

    @Test("Decodes avatar_thumbhash from the user payload")
    func decodesAvatarThumbhash() throws {
        let json = """
        {
          "id": "user_1",
          "username": "ann",
          "avatar": "avatars/abc.webp",
          "avatar_thumbhash": "AQIDBAU=",
          "ml_kem768_public_key": "mlkem",
          "x448_public_key": "ecdh",
          "ed448_public_key": "ed",
          "date": "2023-11-14T22:13:20Z"
        }
        """
        let user = try JSONDecoder.bloomDecoder.decode(User.self, from: Data(json.utf8))
        #expect(user.avatar == "avatars/abc.webp")
        #expect(user.avatarThumbhash == "AQIDBAU=")
    }
}
