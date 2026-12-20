//
//  MessagesStoreInvariantsTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Messages store invariants")
struct MessagesStoreInvariantsTests {
    private static let attachment = MediaAttachment(
        id: "media-1",
        kind: "image",
        name: "photo.jpg",
        mimeType: "image/jpeg",
        size: 100,
        fileUrl: "https://example.com/photo",
        encryptedSize: 120,
        chunkSize: 1 << 20
    )

    @Test("Randomized operations preserve store invariants")
    func randomizedOperationsPreserveInvariants() async {
        let machine = InvariantStateMachine(seed: 0xB100_2026)
        for _ in 0 ..< 320 {
            await machine.step()
        }
        for operation in InvariantStateMachine.Operation.allCases {
            #expect(machine.count(for: operation) > 0)
        }
    }

    @Test("Attachments and reply metadata survive a seen update")
    func seenPreservesMetadata() {
        let store = Self.metadataStore()
        let before = metadataSnapshot(store)

        store.applySeen(Self.seenEvent(id: 8))

        assertStoreInvariants(store, before: before)
        Self.assertMetadata(store)
        #expect(store.data.first { $0.id == 8 }?.seenAt != nil)
    }

    @Test("Attachments and reply metadata survive a duplicate echo")
    func duplicateEchoPreservesMetadata() {
        let store = Self.metadataStore()
        let before = metadataSnapshot(store)

        store.receive(Self.echo(id: 8))

        assertStoreInvariants(store, before: before)
        Self.assertMetadata(store)
    }

    private static func metadataStore() -> MessagesStore {
        let store = MessagesStore(
            chatID: 1,
            backend: FakeAPI(),
            currentUserID: "user_me",
            retryDelayMilliseconds: 0
        )
        let parent = MessageItem(id: 7, content: "parent", date: "", me: false)
        let message = MessageItem(
            id: 8,
            clientMessageId: "client-8",
            content: "hi",
            date: "",
            me: true,
            replyToID: 7,
            replyPreview: "parent",
            threadRootID: 7,
            threadReplyCount: 2,
            attachments: [attachment]
        )
        store.replaceAll([parent, message])
        return store
    }

    private static func seenEvent(id: Int) -> MessageSeenEvent {
        MessageSeenEvent(
            type: "message.seen",
            userId: "user_1",
            chatId: 1,
            seenAt: Date(timeIntervalSince1970: 1_700_000_100),
            lastReadMessageId: id,
            messages: [id]
        )
    }

    private static func echo(id: Int) -> DecryptedMessageWithReply {
        DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                clientMessageId: "client-8",
                content: "hi",
                authorId: "user_me",
                timestamp: 1_700_000_008,
                createdAt: Date(timeIntervalSince1970: 1_700_000_008)
            )
        )
    }

    private static func assertMetadata(_ store: MessagesStore) {
        let item = store.data.first { $0.id == 8 }
        #expect(item?.attachments == [attachment])
        #expect(item?.replyToID == 7)
        #expect(item?.replyPreview == "parent")
        #expect(item?.threadRootID == 7)
        #expect(item?.threadReplyCount == 2)
    }
}
