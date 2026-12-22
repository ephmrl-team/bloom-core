@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func isWebSocketConnected() -> Bool {
        client.isWebSocketConnected()
    }

    func registerConnectionListener(_ listener: ClientConnectionListenerProtocol?) {
        client.register(listener)
    }

    func unregisterConnectionListener() {
        client.unregisterConnectionListener()
    }

    func reconnectWebSocket() async throws {
        try await run { client, _ in
            let selector = NSSelectorFromString("reconnectWebSocket")
            if client.responds(to: selector) {
                _ = client.perform(selector)
            }
        }
    }
}
