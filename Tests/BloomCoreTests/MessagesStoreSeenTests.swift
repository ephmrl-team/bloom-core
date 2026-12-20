//
//  MessagesStoreSeenTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

private func imageAttachment() -> MediaAttachment {
    MediaAttachment(
        id: "media-1",
        kind: "image",
        name: "photo.jpg",
        mimeType: "image/jpeg",
        size: 100,
        fileUrl: "https://example.com/photo",
        encryptedSize: 120,
        chunkSize: 1 << 20
    )
}

@Suite("MessagesStore seen")
struct MessagesStoreSeenTests {
    @Test("Seen updates keep message attachments")
    func seenUpdateKeepsAttachments() {
        let attachment = imageAttachment()
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.replaceAll([
            MessageItem(id: 10, content: "caption", date: "", me: true, attachments: [attachment]),
        ])

        store.applySeen(
            MessageSeenEvent(
                type: "message.seen",
                userId: "user_1",
                chatId: 1,
                seenAt: Date(timeIntervalSince1970: 1_700_000_100),
                lastReadMessageId: 10,
                messages: [10]
            )
        )

        #expect(store.data.first?.attachments == [attachment])
        #expect(store.data.first?.seenAt != nil)
    }
}
