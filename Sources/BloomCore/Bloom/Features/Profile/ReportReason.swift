//
//  ReportReason.swift
//  Bloom
//

import Foundation

/// Reasons accepted by the backend report endpoint.
public enum ReportReason: String, CaseIterable {
    case spam
    case harassment
    case illegalContent = "illegal_content"
    case scam
    case other

    public var title: String {
        switch self {
        case .spam: String(localized: "Spam")
        case .harassment: String(localized: "Harassment")
        case .illegalContent: String(localized: "Illegal content")
        case .scam: String(localized: "Scam")
        case .other: String(localized: "Other")
        }
    }
}
