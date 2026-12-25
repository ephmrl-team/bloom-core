@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func updateLinkPreview(chatID: Int, text: String) async throws -> LinkPreviewState {
        let data = try await run { client, _ in
            try client.updateLinkPreview(chatID, url: text)
        }
        return try await BloomRootJSON.decode(LinkPreviewState.self, from: data)
    }

    func getLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        let data = try await run { client, _ in
            try client.getLinkPreview(chatID)
        }
        return try await BloomRootJSON.decode(LinkPreviewState.self, from: data)
    }

    func cancelLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        let data = try await run { client, _ in
            try client.cancelLinkPreview(chatID)
        }
        return try await BloomRootJSON.decode(LinkPreviewState.self, from: data)
    }

    func registerLinkPreviewListener(_ listener: ClientLinkPreviewListenerProtocol?) {
        client.register(listener)
    }

    func unregisterLinkPreviewListener() {
        client.unregisterLinkPreviewListener()
    }
}
