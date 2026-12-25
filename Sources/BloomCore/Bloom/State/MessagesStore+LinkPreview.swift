import Foundation
import OSLog

@MainActor
public extension MessagesStore {
    /// Keeps bloom-root's preview for the composer text current without showing it in the UI yet.
    func updateLinkPreview(_ text: String) {
        guard let backend, pendingSendCount == 0, chatID > 0 else { return }
        let previous = linkPreviewTask
        linkPreviewTask = Task { [weak self] in
            await previous?.value
            guard !Task.isCancelled, let self, pendingSendCount == 0, chatID > 0 else { return }
            do {
                _ = try await backend.updateLinkPreview(chatID: chatID, text: text)
            } catch {
                Logger.bloom.error("link preview update failed: \(error, privacy: .private)")
            }
        }
    }

    /// Starts (or reuses) the preview fetch without waiting for it: send snapshots whatever is ready now.
    internal func updateLinkPreviewForSend(_ text: String, backend: any BloomAPI) async {
        await linkPreviewTask?.value
        guard chatID > 0 else { return }
        do {
            _ = try await backend.updateLinkPreview(chatID: chatID, text: text)
        } catch {
            Logger.bloom.error("link preview send update failed: \(error, privacy: .private)")
        }
    }
}
