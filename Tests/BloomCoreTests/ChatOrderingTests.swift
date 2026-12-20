//
//  ChatOrderingTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Chat ordering")
struct ChatOrderingTests {
    private func chat(
        id: Int,
        pinned: Bool = false,
        pinnedAt: Date? = nil,
        lastMessageAt: Date? = nil
    ) -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: id,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                isPinned: pinned,
                pinnedAt: pinnedAt
            ),
            lastMessage: lastMessageAt.map { lastMessage(id: id, date: $0) }
        )
    }

    private func lastMessage(id: Int, date: Date) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id * 100,
                chatId: id,
                content: "hi",
                authorId: "user_1",
                timestamp: Int64(date.timeIntervalSince1970 * 1000),
                createdAt: date
            )
        )
    }

    private func chatWithoutMessage(id: Int, createdAt: Date) -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: id,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: createdAt
            )
        )
    }

    @Test("Puts pinned chats above newer unpinned chats")
    func pinnedChatsFirst() {
        let pinned = chat(id: 1, pinned: true, pinnedAt: Date(timeIntervalSince1970: 100))
        let unpinned = chat(id: 2, lastMessageAt: Date(timeIntervalSince1970: 200))

        let sorted = ChatOrdering.sorted([unpinned, pinned])

        #expect(sorted.map(\.id) == [1, 2])
    }

    @Test("Orders pinned chats by pin date, then id")
    func ordersPinnedChats() {
        let chats = [
            chat(id: 1, pinned: true, pinnedAt: Date(timeIntervalSince1970: 200)),
            chat(id: 2, pinned: true, pinnedAt: Date(timeIntervalSince1970: 300)),
            chat(id: 3, pinned: true),
            chat(id: 4, pinned: true),
            chat(id: 5, lastMessageAt: Date(timeIntervalSince1970: 900)),
        ]

        let sorted = ChatOrdering.sorted(chats)

        #expect(sorted.map(\.id) == [2, 1, 4, 3, 5])
    }

    @Test("Orders unpinned chats by last activity, then id")
    func ordersUnpinnedChats() {
        let created = Date(timeIntervalSince1970: 500)
        let chats = [
            chat(id: 1, lastMessageAt: Date(timeIntervalSince1970: 300)),
            chat(id: 2, lastMessageAt: Date(timeIntervalSince1970: 400)),
            chatWithoutMessage(id: 3, createdAt: created),
            chat(id: 4, lastMessageAt: Date(timeIntervalSince1970: 400)),
        ]

        let sorted = ChatOrdering.sorted(chats)

        #expect(sorted.map(\.id) == [3, 4, 2, 1])
    }

    @Test("Breaks unpinned createdAt ties by id")
    func breaksCreatedAtTiesByID() {
        let date = Date(timeIntervalSince1970: 500)
        let chats = [
            chatWithoutMessage(id: 1, createdAt: date),
            chatWithoutMessage(id: 2, createdAt: date),
        ]

        #expect(ChatOrdering.sorted(chats).map(\.id) == [2, 1])
        #expect(ChatOrdering.sorted([]).isEmpty)
    }
}
