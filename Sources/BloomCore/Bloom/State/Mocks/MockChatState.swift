//
//  MockChatState.swift
//  Bloom
//

#if DEBUG
    import Foundation

    public struct MockChatState {
        public var mutedChatIDs: Set<Int> = []
        public var pinnedChatIDs: Set<Int> = []
        public var pinnedAtByChatID: [Int: Date] = [:]
        public var deletedChatIDs: Set<Int> = []

        public mutating func setMuted(_ chatID: Int, _ isMuted: Bool) {
            if isMuted {
                mutedChatIDs.insert(chatID)
            } else {
                mutedChatIDs.remove(chatID)
            }
        }

        public mutating func setPinned(_ chatID: Int, _ isPinned: Bool) {
            if isPinned {
                pinnedChatIDs.insert(chatID)
            } else {
                pinnedChatIDs.remove(chatID)
            }
            pinnedAtByChatID[chatID] = isPinned ? .now : nil
        }

        public func encodedChats() -> Data? {
            try? MockData.encodedChats(
                mutedChatIDs: mutedChatIDs,
                pinnedChatIDs: pinnedChatIDs,
                pinnedAt: pinnedAtByChatID,
                deletedChatIDs: deletedChatIDs
            )
        }
    }
#endif
