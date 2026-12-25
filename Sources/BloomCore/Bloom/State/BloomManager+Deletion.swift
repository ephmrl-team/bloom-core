import Foundation
import OSLog

@MainActor
public extension BloomManager {
    @discardableResult
    func deleteChat(_ chatID: Int, forEveryone: Bool = false) async -> Bool {
        do {
            _ = try await backend.deleteChat(chatID: chatID, forEveryone: forEveryone)
            conversations.removeAll { $0.id == chatID }
            pendingChats.removeValue(forKey: chatID)
            linkPreviewStates[chatID] = nil
            if activeMessagesStore?.chatID == chatID {
                activeMessagesStore = nil
            }
            return true
        } catch {
            Logger.bloom.error("chat delete failed: \(error, privacy: .private)")
            return false
        }
    }

    @discardableResult
    func deleteMessage(_ messageID: Int, in chatID: Int, forEveryone: Bool = false) async -> Bool {
        do {
            let event = try await backend.deleteMessage(messageID: messageID, forEveryone: forEveryone)
            applyDeletion(event, fallbackChatID: chatID, fallbackMessageIDs: [messageID])
            return true
        } catch {
            Logger.bloom.error("message delete failed: \(error, privacy: .private)")
            return false
        }
    }

    func handleMessagesDeleted(_ event: MessageDeletedEvent) {
        applyDeletion(event, fallbackChatID: event.chatId, fallbackMessageIDs: event.messageIds)
    }

    private func applyDeletion(
        _ event: MessageDeletedEvent,
        fallbackChatID: Int,
        fallbackMessageIDs: [Int]
    ) {
        let chatID = event.chatId == 0 ? fallbackChatID : event.chatId
        let messageIDs = event.messageIds.isEmpty ? fallbackMessageIDs : event.messageIds
        guard activeMessagesStore?.chatID == chatID else { return }
        activeMessagesStore?.applyDeletion(messageIDs: messageIDs)
    }
}
