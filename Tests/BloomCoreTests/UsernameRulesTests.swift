//
//  UsernameRulesTests.swift
//  Bloom
//

@testable import BloomCore
import Testing

@Suite("Username rules")
struct UsernameRulesTests {
    @Test("Accepts valid usernames at the length boundaries")
    func acceptsValidUsernames() {
        let longest = "a" + String(repeating: "b", count: 28) + "9"

        for username in ["abc", "a_b", "a-b", "a1b", longest] {
            #expect(UsernameRules.isValid(username))
            #expect(UsernameRules.validate(username) == nil)
        }
    }

    @Test("Rejects usernames outside the length range")
    func rejectsInvalidLengths() {
        let tooLong = "a" + String(repeating: "b", count: 30)

        #expect(UsernameRules.validate("ab") == .tooShort)
        #expect(UsernameRules.validate(tooLong) == .tooLong)
        #expect(UsernameRules.isValid("ab") == false)
    }

    @Test("Rejects non-Latin letters")
    func rejectsNonLatinLetters() {
        #expect(UsernameRules.validate("абв") == .nonLatinLetters)
        #expect(UsernameRules.validate("ébc") == .nonLatinLetters)
    }

    @Test("Rejects characters outside the allowed set")
    func rejectsInvalidCharacters() {
        #expect(UsernameRules.validate("Abc") == .invalidCharacters)
        #expect(UsernameRules.validate("ab c") == .invalidCharacters)
        #expect(UsernameRules.validate("ab.c") == .invalidCharacters)
    }

    @Test("Rejects invalid first and last characters")
    func rejectsInvalidEdges() {
        #expect(UsernameRules.validate("1ab") == .startsWithLetter)
        #expect(UsernameRules.validate("_ab") == .startsWithLetter)
        #expect(UsernameRules.validate("ab-") == .endsWithLetterOrDigit)
        #expect(UsernameRules.validate("ab_") == .endsWithLetterOrDigit)
    }

    @Test("Rejects double hyphens and exposes messages")
    func rejectsDoubleHyphen() {
        #expect(UsernameRules.validate("a--b") == .doubleHyphen)
        #expect(UsernameRules.ValidationError.doubleHyphen.message.isEmpty == false)
        #expect(UsernameRules.lengthRange == 3 ... 30)
    }
}
