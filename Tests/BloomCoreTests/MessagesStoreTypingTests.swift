//
//  MessagesStoreTypingTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Messages store typing")
struct MessagesStoreTypingTests {
    private func message(id: Int, authorId: String) -> DecryptedMessageWithReply {
        let now = Date()
        return DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                content: "hi",
                authorId: authorId,
                timestamp: Int64(now.timeIntervalSince1970 * 1000),
                createdAt: now
            )
        )
    }

    @Test("Adds one typing bubble at the end")
    func addsTypingBubble() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)

        store.setPeerTyping(true)
        let renderID = store.data.last?.renderID
        store.setPeerTyping(true)

        #expect(store.data.map(\.id) == [MessagesStore.typingItemID])
        #expect(store.data.last?.isTyping == true)
        #expect(store.data.last?.renderID == renderID)
        #expect(store.rows.last?.isDay == false)
        #expect(store.peerIsTyping)
    }

    @Test("Keeps the typing bubble last while sending a message")
    func keepsTypingBubbleLast() async {
        let api = FakeAPI()
        api.sendResult = .success(message(id: 5, authorId: "user_me"))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.setPeerTyping(true)

        let task = store.send("hi")
        #expect(store.data.map(\.id) == [-1, MessagesStore.typingItemID])
        #expect(await task.value)
        #expect(store.data.map(\.id) == [5, MessagesStore.typingItemID])
    }

    @Test("Morphs the typing bubble into a peer message")
    func morphsTypingIntoMessage() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.setPeerTyping(true)
        let typingRenderID = store.data.last?.renderID

        store.receive(message(id: 10, authorId: "user_1"))

        #expect(store.data.map(\.id) == [10])
        #expect(store.data.last?.renderID == typingRenderID)
        #expect(store.data.contains(where: \.isTyping) == false)
        #expect(store.peerIsTyping == false)
        #expect(store.typingRenderID == nil)
        #expect(store.rowsTypingMorph)
    }

    @Test("A morphed message joins the previous incoming group")
    func morphJoinsPreviousGroup() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.receive(message(id: 1, authorId: "user_1"))
        store.setPeerTyping(true)

        store.receive(message(id: 2, authorId: "user_1"))

        guard case let .message(_, firstStart, firstEnd) = store.rows[store.rows.count - 2],
              case let .message(_, secondStart, secondEnd) = store.rows[store.rows.count - 1]
        else {
            Issue.record("expected two incoming messages at the tail")
            return
        }
        #expect(firstStart)
        #expect(!firstEnd)
        #expect(!secondStart)
        #expect(secondEnd)
        #expect(store.rowsTypingMorph)
        #expect(store.rowUpdates?.count == 2)
    }

    @Test("A stopped typing bubble still morphs into a message")
    func stoppedTypingMorphs() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.setPeerTyping(true)
        let renderID = store.data.last?.renderID
        store.setPeerTyping(false)

        store.receive(message(id: 10, authorId: "user_1"))

        #expect(store.data.map(\.id) == [10])
        #expect(store.data.last?.renderID == renderID)
        #expect(store.peerIsTyping == false)
    }

    @Test("An own message leaves the typing bubble in place")
    func ownMessageKeepsTypingBubble() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.setPeerTyping(true)

        store.receive(message(id: 11, authorId: "user_me"))

        #expect(store.data.map(\.id) == [11, MessagesStore.typingItemID])
    }

    @Test("Starting typing again cancels the pending removal")
    func restartCancelsRemoval() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.setPeerTyping(true)
        let renderID = store.data.last?.renderID

        store.setPeerTyping(false)
        store.setPeerTyping(true)

        #expect(store.peerIsTyping)
        #expect(store.data.map(\.id) == [MessagesStore.typingItemID])
        #expect(store.data.last?.renderID == renderID)
    }

    @Test("Ignores stop events when no bubble exists")
    func stopWithoutStartIsNoOp() {
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)

        store.setPeerTyping(false)

        #expect(store.data.isEmpty)
        #expect(store.peerIsTyping == false)
    }
}
