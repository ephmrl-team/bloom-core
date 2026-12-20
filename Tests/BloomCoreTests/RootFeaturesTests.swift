//
//  RootFeaturesTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("bloom-root v1.1 payloads and features")
struct RootFeaturesTests {
    private let decoder = JSONDecoder.bloomDecoder

    @Test("Decodes media metadata with base64 waveform")
    func decodesMediaAttachment() throws {
        let json = """
        {
          "id": "media-1",
          "kind": "voice",
          "name": "voice.ogg",
          "mime_type": "audio/ogg",
          "size": 12,
          "duration_ms": 3000,
          "waveform": "AQID",
          "file_url": "https://example.com/media",
          "encrypted_size": 20,
          "chunk_size": 1048576
        }
        """
        let attachment = try decoder.decode(MediaAttachment.self, from: Data(json.utf8))

        #expect(attachment.id == "media-1")
        #expect(attachment.mimeType == "audio/ogg")
        #expect(attachment.durationMs == 3000)
        #expect(attachment.waveform == Data([1, 2, 3]))
        #expect(attachment.encryptedSize == 20)
    }

    @Test("Decodes attachments on messages")
    func decodesAttachmentsOnMessages() throws {
        let json = """
        {
          "id": 5,
          "chat_id": 2,
          "content": "caption",
          "attachments": [{
            "id": "m1",
            "kind": "image",
            "name": "photo.jpg",
            "mime_type": "image/jpeg",
            "size": 100,
            "width": 10,
            "height": 20,
            "file_url": "https://example.com/photo",
            "encrypted_size": 120,
            "chunk_size": 1048576
          }],
          "author_id": "user_1",
          "timestamp": 1700000000000,
          "created_at": "2023-11-14T22:13:20Z"
        }
        """
        let message = try decoder.decode(DecryptedMessageWithReply.self, from: Data(json.utf8))
        #expect(message.attachments.count == 1)
        #expect(message.attachments.first?.width == 10)
    }

    @Test("Decodes avatar on users")
    func decodesAvatarOnUsers() throws {
        let json = """
        {
          "id": "user_1",
          "username": "ann",
          "display_name": "Ann",
          "description": null,
          "avatar": "https://example.com/avatar.jpg",
          "ml_kem768_public_key": "mlkem",
          "x448_public_key": "ecdh",
          "ed448_public_key": "ed",
          "date": "2023-11-14T22:13:20Z"
        }
        """
        let user = try decoder.decode(User.self, from: Data(json.utf8))
        #expect(user.avatar == "https://example.com/avatar.jpg")
    }

    @Test("Decodes a draft")
    func decodesDraft() throws {
        let json = """
        { "chat_id": 7, "content": "hello", "updated_at": "0001-01-01T00:00:00Z" }
        """
        let draft = try decoder.decode(Draft.self, from: Data(json.utf8))
        #expect(draft.chatId == 7)
        #expect(draft.content == "hello")
    }

    @Test("Decodes persisted unsent messages")
    func decodesUnsent() throws {
        let json = """
        [{
          "id": 9,
          "chat_id": 7,
          "reply_to": 4,
          "content": "retry me",
          "client_message_id": "client-9",
          "timestamp": 1700000000000,
          "created_at": "2023-11-14T22:13:20Z"
        }]
        """
        let unsent = try decoder.decode([UnsentMessage].self, from: Data(json.utf8))
        #expect(unsent.first?.attachments.isEmpty == true)
        #expect(unsent.first?.replyTo == 4)
    }

    @Test("Decodes message deletion events")
    func decodesMessageDeleted() throws {
        let json = """
        {
          "type": "message.deleted",
          "id": 3,
          "chat_id": 7,
          "message_ids": [9, 10],
          "for_everyone": true,
          "deleted_at": "2023-11-14T22:13:20Z"
        }
        """
        let deleted = try decoder.decode(MessageDeletedEvent.self, from: Data(json.utf8))
        #expect(deleted.messageIds == [9, 10])
        #expect(deleted.forEveryone)
    }

    @Test("Decodes media quota")
    func decodesMediaQuota() throws {
        let json = """
        {
          "total": { "limit": 100, "used": 10, "reserved": 5, "remaining": 85 },
          "pending": 1,
          "max_file_size": 25,
          "max_blob_size": 30,
          "max_pending": 3
        }
        """
        let quota = try decoder.decode(MediaQuota.self, from: Data(json.utf8))
        #expect(quota.total.remaining == 85)
        #expect(quota.maxFileSize == 25)
    }

    @Test("Decodes media file list")
    func decodesMediaFileList() throws {
        let json = """
        {
          "items": [{
            "id": 4,
            "file_url": "https://example.com/file",
            "size": 50,
            "created_at": "2023-11-14T22:13:20Z"
          }],
          "next_cursor": 4,
          "has_more": true
        }
        """
        let list = try decoder.decode(MediaFileList.self, from: Data(json.utf8))
        #expect(list.items.first?.id == 4)
        #expect(list.hasMore)
    }

    @Test("Sends attachment messages")
    func storeSendsAttachments() async {
        let attachment = MediaAttachment(
            id: "media-1",
            kind: "image",
            name: "photo.jpg",
            mimeType: "image/jpeg",
            size: 100,
            fileUrl: "https://example.com/photo",
            encryptedSize: 120,
            chunkSize: 1 << 20
        )
        let api = FakeAPI()
        api.sendResult = .success(Fixtures.message(id: 10, content: "caption"))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me", retryDelayMilliseconds: 0)

        let sent = await store.send(attachments: [attachment], caption: "caption").value
        #expect(sent)
        #expect(api.sentAttachmentMessages.count == 1)
        #expect(api.sentAttachmentMessages.first?.attachments == [attachment])
        #expect(store.data.first?.attachments == [attachment])
    }

    @Test("Deletes a message in the store")
    func storeDeletesMessage() async {
        let api = FakeAPI()
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me", retryDelayMilliseconds: 0)
        store.replaceAll([
            MessageItem(id: 1, content: "one", date: "", me: false),
            MessageItem(id: 2, content: "two", date: "", me: false),
        ])

        #expect(await store.deleteMessage(2))
        #expect(store.data.map(\.id) == [1])
    }

    @Test("Clears reply target and unsent state when a message is deleted")
    func deletionClearsReplyAndUnsent() {
        let store = MessagesStore()
        let target = MessageItem(id: 7, content: "parent", date: "", me: false)
        store.replaceAll([target])
        store.beginReply(target)
        store.markUnsent(7)

        store.applyDeletion(messageIDs: [7])

        #expect(store.data.isEmpty)
        #expect(store.replyTarget == nil)
        #expect(store.unsentMessageIDs.isEmpty)
    }
}
