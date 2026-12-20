//
//  BloomManager+Pin.swift
//  Bloom
//

import OSLog

extension BloomManager {
    public static let maxPinnedChats = 10

    public func setChatPinned(chatID: Int, isPinned: Bool) async {
        if isPinned, !isChatPinned(chatID), pinnedChatCount >= Self.maxPinnedChats {
            isPinLimitReached = true
            return
        }

        do {
            try await backend.setChatPinned(chatID: chatID, isPinned: isPinned)
        } catch {
            if isPinLimitError(error) {
                isPinLimitReached = true
            } else {
                Logger.bloom.error("chat pin failed: \(error, privacy: .private)")
            }
            return
        }

        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        var chat = conversations[index]
        chat.rawChat.isPinned = isPinned
        chat.rawChat.pinnedAt = isPinned ? .now : nil
        var updated = conversations
        updated[index] = chat
        conversations = ChatOrdering.sorted(updated)
    }

    private func isChatPinned(_ chatID: Int) -> Bool {
        conversations.first(where: { $0.id == chatID })?.isPinned == true
    }

    private var pinnedChatCount: Int {
        conversations.filter(\.isPinned).count
    }

    private func isPinLimitError(_ error: Error) -> Bool {
        let description = error.localizedDescription.lowercased()
        return description.contains("pinned chat limit")
            || description.contains("pin limit reached")
    }
}
