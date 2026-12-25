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
        markUnsent(pendingID, serverID: message.id)
        appendItem(item)
    }
}

@MainActor
public extension MessagesStore {
    /// Resends a failed row, using the server's unsent id when the row was restored from disk.
    @discardableResult
    func resendUnsent(_ item: MessageItem) async -> Bool {
        guard isUnsent(item), let backend else { return false }
        if let serverID = unsentServerID(for: item.id) {
            if item.attachments.isEmpty {
                await updateLinkPreviewForSend(item.content, backend: backend)
            }
            do {
                let message = try await backend.resendUnsentMessage(id: serverID)
                resolvePending(item, message: message)
                onMessageSent?(chatID, message)
                return true
            } catch {
                Logger.bloom.error("unsent resend failed: \(error, privacy: .private)")
                return false
            }
        }
        return await deliver(item, backend: backend)
    }

    @discardableResult
    func deleteUnsent(_ item: MessageItem) async -> Bool {
        guard isUnsent(item) else { return false }
        if let serverID = unsentServerID(for: item.id), let backend {
            do {
                try await backend.deleteUnsentMessage(id: serverID)
            } catch {
                Logger.bloom.error("unsent delete failed: \(error, privacy: .private)")
                return false
            }
        }
        removeItems { $0.id == item.id }
        clearUnsent(item.id)
        return true
    }
}
