//
//  ServerStatusProbe.swift
//  Bloom
//

import Foundation

/// Measures round-trip latency to the existing Bloom API host.
public protocol ServerStatusProbe: Sendable {
    nonisolated func measureLatencyMilliseconds() async -> Int?
}

/// A lightweight HEAD request to the API host; it never adds a new endpoint.
public struct HTTPServerStatusProbe: ServerStatusProbe {
    public let url: URL?
    public let timeout: TimeInterval

    public init(
        url: URL? = URL(string: "https://api.thebloom.pw"),
        timeout: TimeInterval = 5
    ) {
        self.url = url
        self.timeout = timeout
    }

    public nonisolated func measureLatencyMilliseconds() async -> Int? {
        guard let url else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        let clock = ContinuousClock()
        let start = clock.now
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode < 500 else {
                return nil
            }
            let elapsed = start.duration(to: clock.now)
            let milliseconds = Double(elapsed.components.seconds) * 1000
                + Double(elapsed.components.attoseconds) / 1_000_000_000_000_000
            return max(0, Int(milliseconds.rounded()))
        } catch {
            return nil
        }
    }
}
