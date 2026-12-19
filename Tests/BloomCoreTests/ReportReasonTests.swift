//
//  ReportReasonTests.swift
//  Bloom
//

@testable import BloomCore
import Testing

@Suite("Report reasons")
struct ReportReasonTests {
    @Test("Matches the values accepted by the backend")
    func matchesBackend() {
        #expect(ReportReason.allCases.map(\.rawValue) == [
            "spam",
            "harassment",
            "illegal_content",
            "scam",
            "other",
        ])
    }
}
