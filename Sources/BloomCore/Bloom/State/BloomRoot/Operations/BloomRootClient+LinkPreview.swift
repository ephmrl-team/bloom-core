@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func updateLinkPreview(chatID: Int, text: String) async throws -> LinkPreviewState {
        try await run { client, _ in
            let data = try client.updateLinkPreview(chatID, url: text)
            return try BloomRootProtoDecoder.decodeLinkPreviewState(data)
        }
    }

    func getLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        try await run { client, _ in
            let data = try client.getLinkPreview(chatID)
            return try BloomRootProtoDecoder.decodeLinkPreviewState(data)
        }
    }

    func cancelLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        try await run { client, _ in
            let data = try client.cancelLinkPreview(chatID)
            return try BloomRootProtoDecoder.decodeLinkPreviewState(data)
        }
    }

    func registerLinkPreviewListener(_ listener: (any MobileLinkPreviewListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterLinkPreviewListener() {
        client.unregisterLinkPreviewListener()
    }
}
