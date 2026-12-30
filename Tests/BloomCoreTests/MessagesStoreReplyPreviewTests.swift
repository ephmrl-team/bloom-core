//
//  MessagesStoreReplyPreviewTests.swift
//  Bloom
//

import BloomCore
import Foundation
import Testing

@MainActor
struct MessagesStoreReplyPreviewTests {
    @Test("A reply to a voice message keeps a readable quote")
    func voiceReplyPreviewLabel() {
        let attachment = MediaAttachment(
            id: "voice-1",
            kind: "voice",
            name: "voice.ogg",
            mimeType: "audio/ogg;codecs=opus",
            size: 1024,
            fileUrl: "",
            encryptedSize: 1024,
            chunkSize: 1024
        )
        let target = MessageItem(id: 7, content: "", date: "", me: false, attachments: [attachment])
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.replaceAll([target])
        store.beginReply(target)

        store.send("hi")

        #expect(store.data.last?.replyPreview == String(localized: "Voice message"))
    }

    @Test("An incoming reply fills its quote from the loaded target")
    func incomingReplyFillsPreview() {
        let target = MessageItem(id: 7, content: "parent", date: "", me: false)
        let reply = MessageItem(id: 8, content: "answer", date: "", me: false, replyToID: 7)
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)

        store.replaceAll([target])
        store.appendItem(reply)

        #expect(store.data.last?.replyPreview == "parent")
    }

    @Test("A thread root without reply_to becomes the quoted target")
    func threadRootInfersReplyTarget() {
        let target = MessageItem(id: 7, content: "root", date: "", me: false)
        let reply = MessageItem(id: 8, content: "answer", date: "", me: false, threadRootID: 7)
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)

        store.replaceAll([target, reply])

        #expect(store.data.last?.replyToID == 7)
        #expect(store.data.last?.replyPreview == "root")
    }

    @Test("A photo or empty target still shows a readable quote")
    func attachmentReplyPreviewLabels() {
        let photo = MediaAttachment(
            id: "photo-1",
            kind: "image",
            name: "photo.jpg",
            mimeType: "image/jpeg",
            size: 1024,
            fileUrl: "",
            encryptedSize: 1024,
            chunkSize: 1024
        )
        let photoTarget = MessageItem(id: 7, content: "", date: "", me: false, attachments: [photo])
        let emptyTarget = MessageItem(id: 9, content: " ", date: "", me: false)
        let photoReply = MessageItem(id: 8, content: "nice", date: "", me: false, replyToID: 7)
        let emptyReply = MessageItem(id: 10, content: "hm", date: "", me: false, replyToID: 9)
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)

        store.replaceAll([photoTarget, photoReply, emptyTarget, emptyReply])

        #expect(store.data.first { $0.id == 8 }?.replyPreview == String(localized: "Photo"))
        #expect(store.data.first { $0.id == 10 }?.replyPreview == String(localized: "Message"))
    }

    @Test("A reply waiting for an older target is backfilled when it arrives")
    func backfillsWhenTargetLoads() {
        let reply = MessageItem(id: 8, content: "answer", date: "", me: false, replyToID: 7)
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.replaceAll([reply])
        #expect(store.data.last?.replyPreview == String(localized: "Message"))

        let target = MessageItem(id: 7, content: "parent", date: "", me: false)
        store.prependItems([target])

        #expect(store.data.last?.replyPreview == "parent")
        #expect(store.rowUpdates?.contains { $0.row.id == .message(reply.renderID) } == true)
    }

    @Test("Replacing a reply notifies its root row")
    func replaceReplyUpdatesRoot() {
        let target = MessageItem(id: 7, content: "parent", date: "", me: false)
        let reply = MessageItem(id: 8, content: "answer", date: "", me: false, replyToID: 7)
        let store = MessagesStore(chatID: 1, backend: FakeAPI(), currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.replaceAll([target, reply])
        let edited = MessageItem(
            id: 8,
            content: "edited",
            date: "",
            me: false,
            renderID: reply.renderID,
            replyToID: 7,
            replyPreview: "parent",
            threadRootID: 7
        )

        store.replaceItem(at: 1, with: edited)

        #expect(store.rowUpdates?.contains { update in
            if case let .message(item, _, _) = update.row {
                return item.id == 7
            }
            return false
        } == true)
    }
}
