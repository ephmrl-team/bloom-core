//
//  UsernameRules.swift
//  Bloom
//

import Foundation

/// Matches the backend's username validation: 3–30 chars, starts with a letter, ends with a letter or digit.
public enum UsernameRules {
    public static let pattern = "^[a-z][a-z0-9_-]*[a-z0-9]$"
    public static let lengthRange = 3 ... 30
    private static let allowedCharacters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789_-")

    public enum ValidationError: String {
        case tooShort
        case tooLong
        case nonLatinLetters
        case invalidCharacters
        case startsWithLetter
        case endsWithLetterOrDigit
        case doubleHyphen

        public var message: String {
            switch self {
            case .tooShort:
                String(localized: "Username must be at least 3 characters.")
            case .tooLong:
                String(localized: "Username must be at most 30 characters.")
            case .nonLatinLetters:
                String(localized: "Username can only use Latin letters a-z.")
            case .invalidCharacters:
                String(localized: "Username can only contain lowercase Latin letters a-z, digits 0-9, - and _.")
            case .startsWithLetter:
                String(localized: "Username must start with a letter.")
            case .endsWithLetterOrDigit:
                String(localized: "Username must end with a letter or digit.")
            case .doubleHyphen:
                String(localized: "Username cannot contain --.")
            }
        }
    }

    public static func validate(_ username: String) -> ValidationError? {
        if username.count < lengthRange.lowerBound {
            return .tooShort
        }
        if username.count > lengthRange.upperBound {
            return .tooLong
        }
        if username.contains(where: { $0.isLetter && !$0.isASCII }) {
            return .nonLatinLetters
        }
        if username.unicodeScalars.contains(where: { !allowedCharacters.contains($0) }) {
            return .invalidCharacters
        }
        if let first = username.first, !first.isLetter {
            return .startsWithLetter
        }
        if let last = username.last, !(last.isLetter || last.isNumber) {
            return .endsWithLetterOrDigit
        }
        if username.contains("--") {
            return .doubleHyphen
        }
        if username.range(of: pattern, options: .regularExpression) == nil {
            return .invalidCharacters
        }
        return nil
    }

    public static func isValid(_ username: String) -> Bool {
        validate(username) == nil
    }
}
