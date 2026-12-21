//
//  ServerStatusTests.swift
//  BloomCoreTests
//

@testable import BloomCore
import Foundation
import Testing

private actor ScriptedProbe: ServerStatusProbe {
    private var results: [Int?]

    init(_ results: [Int?]) {
        self.results = results
    }

    nonisolated func measureLatencyMilliseconds() async -> Int? {
        await next()
    }

    private func next() -> Int? {
        guard !results.isEmpty else { return nil }
        return results.removeFirst()
    }
}

@Suite("ServerStatus")
struct ServerStatusTests {
    @Test("Monitor records latency history and caps it")
    func recordsAndCapsHistory() async {
        let probe = ScriptedProbe([42, 55, nil, 70])
        let monitor = ServerStatusMonitor(
            probe: probe,
            address: "api.thebloom.pw",
            apiVersion: "1.1.0-beta",
            historyLimit: 3
        )

        #expect(!monitor.hasChecked)
        #expect(monitor.latestLatency == nil)
        #expect(!monitor.isReachable)

        await monitor.refresh()
        #expect(monitor.samples == [42])
        #expect(monitor.latestLatency == 42)
        #expect(monitor.isReachable)
        #expect(monitor.hasChecked)

        await monitor.refresh()
        await monitor.refresh()
        await monitor.refresh()
        #expect(monitor.samples.count == 3)
        #expect(monitor.samples == [55, nil, 70])
        #expect(monitor.latestLatency == 70)
        #expect(monitor.address == "api.thebloom.pw")
        #expect(monitor.apiVersion == "1.1.0-beta")
    }

    @Test("A failed probe reports unreachable")
    func failedProbe() async {
        let monitor = ServerStatusMonitor(
            probe: ScriptedProbe([nil]),
            apiVersion: "1.1.0-beta"
        )

        await monitor.refresh()

        #expect(monitor.hasChecked)
        #expect(!monitor.isChecking)
        #expect(monitor.samples == [nil])
        #expect(monitor.latestLatency == nil)
        #expect(!monitor.isReachable)
    }
}
