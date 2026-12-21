import Foundation
import OSLog

public extension MessagesStore {
    /// Loads a thread through the SDK. The SDK reads its cache first, falls back
    /// to the server, and returns the root message object together with its replies.
    func loadThread(_ messageID: Int, count: Int = 100) async {
        guard let backend, chatID > 0, messageID > 0 else { return }

        async let deletions: Void = syncDeletions()
        do {
            let messages = try await backend.loadThreadMessages(
                ThreadPage(chatID: chatID, messageID: messageID, count: count)
            )
            if !messages.isEmpty {
                mergeData(with: messages)
                markIncomingAsSeen()
            }
        } catch {
            Logger.bloom.error("thread load failed: \(error, privacy: .private)")
        }
        await deletions
    }
}
