import Foundation
import OSLog

@MainActor
public extension MessagesStore {
    /// Applies a server deletion event without waiting for the next sync.
    func applyDeletion(messageIDs: [Int]) {
        guard !messageIDs.isEmpty else { return }
        let removed = Set(messageIDs)
        if let target = replyTarget, removed.contains(target.id) {
            replyTarget = nil
        }
        clearUnsent(removed)
        removeItems { removed.contains($0.id) }
    }

    @discardableResult
    func deleteMessage(_ id: Int, forEveryone: Bool = false) async -> Bool {
        guard let backend else { return false }
        do {
            let event = try await backend.deleteMessage(messageID: id, forEveryone: forEveryone)
            applyDeletion(messageIDs: event.messageIds.isEmpty ? [id] : event.messageIds)
            return true
        } catch {
            Logger.bloom.error("message delete failed: \(error, privacy: .private)")
            return false
        }
    }
}
