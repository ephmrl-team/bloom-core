@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func isWebSocketConnected() -> Bool {
        client.isWebSocketConnected()
    }

    func registerConnectionListener(_ listener: (any MobileConnectionListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterConnectionListener() {
        client.unregisterConnectionListener()
    }

    func reconnectWebSocket() async throws {
        try await run { client, _ in
            client.reconnectWebSocket()
        }
    }
}
