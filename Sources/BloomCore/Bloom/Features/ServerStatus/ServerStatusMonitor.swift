//
//  ServerStatusMonitor.swift
//  Bloom
//

import Foundation
import Observation

@Observable
@MainActor
public final class ServerStatusMonitor {
    public let address: String
    public let apiVersion: String
    public let historyLimit: Int
    public private(set) var samples: [Int?] = []
    public private(set) var isChecking = false
    public private(set) var hasChecked = false

    @ObservationIgnored private let probe: any ServerStatusProbe

    public init(
        probe: any ServerStatusProbe = HTTPServerStatusProbe(),
        address: String = "api.thebloom.pw",
        apiVersion: String,
        historyLimit: Int = 24
    ) {
        self.probe = probe
        self.address = address
        self.apiVersion = apiVersion
        self.historyLimit = max(1, historyLimit)
    }

    public var latestLatency: Int? {
        samples.last ?? nil
    }

    public var isReachable: Bool {
        hasChecked && latestLatency != nil
    }

    public func refresh() async {
        guard !isChecking else { return }

        isChecking = true
        let latency = await probe.measureLatencyMilliseconds()
        samples.append(latency)
        if samples.count > historyLimit {
            samples.removeFirst(samples.count - historyLimit)
        }
        hasChecked = true
        isChecking = false
    }
}
