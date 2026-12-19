//
//  FormattingTests.swift
//  BloomCore
//

@testable import BloomCore
import CoreGraphics
import Testing

@Suite("Core formatting helpers")
struct FormattingTests {
    @Test("Converts hex strings to bytes")
    func convertsHexToBytes() {
        #expect("48656c6c6f".hexToBytes() == Array("Hello".utf8))
        #expect("48 65 6C 6C 6F".hexToBytes() == Array("Hello".utf8))
        #expect("zz".hexToBytes().isEmpty)
        #expect("4".hexToBytes().isEmpty)
        #expect("4g6".hexToBytes().isEmpty)
    }

    @Test("Builds initials from a name")
    func buildsInitials() {
        #expect(initials(from: "Ann Lee") == "AL")
        #expect(initials(from: "ann") == "A")
        #expect(initials(from: "Ann Marie Lee") == "AM")
        #expect(initials(from: "").isEmpty)
    }

    @Test("Detects emoji-only text")
    func detectsEmoji() {
        #expect("😀".isOnlyEmojis)
        #expect("😀🎉".isOnlyEmojis)
        #expect("😀 hi".isOnlyEmojis == false)
        #expect("".isOnlyEmojis == false)
        #expect("😀".isSingleEmoji)
        #expect("😀🎉".isSingleEmoji == false)
        #expect("a".isSingleEmoji == false)
    }

    @Test("Message items cache emoji presentation")
    func messageEmojiPresentation() {
        for (text, onlyEmoji, singleEmoji, size) in [
            ("", false, false, CGFloat(0)),
            ("😀", true, true, 120),
            ("😀🎉", true, false, 80),
            ("😀😀😀😀😀😀", true, false, 32),
            ("hello", false, false, 32),
        ] {
            let item = MessageItem(id: 1, content: text, date: "", me: false)
            #expect(item.isOnlyEmojis == onlyEmoji)
            #expect(item.isSingleEmoji == singleEmoji)
            #expect(item.emojiSize == size)
        }
    }

    @Test("Trims whitespace and newlines")
    func trimsText() {
        #expect("  hi \n".trim() == "hi")
        #expect("hi".trim() == "hi")
    }
}
