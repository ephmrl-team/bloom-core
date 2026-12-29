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
}
