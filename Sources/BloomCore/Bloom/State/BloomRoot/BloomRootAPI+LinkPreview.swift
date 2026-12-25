import Foundation

extension BloomRootAPI {
    func updateLinkPreview(chatID: Int, text: String) async throws -> LinkPreviewState {
        try await client.updateLinkPreview(chatID: chatID, text: text)
    }

    func getLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        try await client.getLinkPreview(chatID: chatID)
    }

    func cancelLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        try await client.cancelLinkPreview(chatID: chatID)
    }
}
