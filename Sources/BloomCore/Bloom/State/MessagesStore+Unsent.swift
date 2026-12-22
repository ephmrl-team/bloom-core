import Foundation
import OSLog

@MainActor
extension MessagesStore {
    /// Restores rows persisted by bloom-root after failed sends in a previous run.
    func loadUnsent(_ backend: any BloomAPI) async {
        guard chatID > 0 else { return }
        do {
            let unsent = try await backend.getUnsentMessages(chatID: chatID)
            for message in unsent {
                appendUnsent(message)
            }
        } catch {
            Logger.bloom.error("unsent messages load failed: \(error, privacy: .private)")
        }
    }

    private func appendUnsent(_ message: UnsentMessage) {
        guard !message.clientMessageId.isEmpty,
              clientIndexByID[message.clientMessageId] == nil
        else { return }
        let pendingID = nextPendingID
        nextPendingID -= 1
        let rootID = message.replyTo.map { threadRoot(for: $0) }
        let item = MessageItem(
            id: pendingID,
            clientMessageId: message.clientMessageId,
            content: message.content,
            date: Self.formatted(message.createdAt),
            sentAt: message.createdAt,
            me: true,
            replyToID: message.replyTo,
            threadRootID: rootID,
            attachments: message.attachments,
            preview: message.preview
        )
        markUnsent(pendingID)
        appendItem(item)
    }
}
