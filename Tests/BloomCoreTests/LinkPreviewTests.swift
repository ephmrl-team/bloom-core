//
//  LinkPreviewTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Link previews")
struct LinkPreviewTests {
    private let decoder = JSONDecoder.bloomDecoder
    private let previewJSON = """
    {
      "url": "https://example.com/post",
      "title": "Example title",
      "description": "Example description",
      "site_name": "Example",
      "image": {
        "id": "img_1",
        "kind": "image",
        "name": "cover.webp",
        "mime_type": "image/webp",
        "size": 1234,
        "width": 1200,
        "height": 630,
        "thumbhash": "hash",
        "file_url": "https://cdn.example.com/img_1",
        "encrypted_size": 2048,
        "chunk_size": 1024
      }
    }
    """

    @Test("Decodes a link preview on a message and maps it into MessageItem")
    func decodesMessagePreview() throws {
        let json = """
        {
          "id": 7,
          "chat_id": 3,
          "content": "https://example.com/post",
          "author_id": "user_1",
          "timestamp": 1700000000000,
          "created_at": "2023-11-14T22:13:20Z",
          "attachments": [],
          "preview": \(previewJSON)
        }
        """
        let message = try decoder.decode(DecryptedMessageWithReply.self, from: Data(json.utf8))
        #expect(message.preview?.url == "https://example.com/post")
        #expect(message.preview?.title == "Example title")
        #expect(message.preview?.siteName == "Example")
        #expect(message.preview?.image?.id == "img_1")

        let item = MessageItem(message, currentUserID: "user_me")
        #expect(item.preview == message.preview)
        #expect(item.withThreadRootID(7).preview == message.preview)
        #expect(item.withSeenAt(.now).preview == message.preview)
    }

    @Test("Decodes a link preview on an unsent message and restores it")
    func decodesUnsentPreview() async throws {
        let json = """
        {
          "id": 9,
          "chat_id": 3,
          "content": "https://example.com/post",
          "attachments": [],
          "client_message_id": "client-9",
          "timestamp": 1700000000000,
          "created_at": "2023-11-14T22:13:20Z",
          "preview": \(previewJSON)
        }
        """
        let unsent = try decoder.decode(UnsentMessage.self, from: Data(json.utf8))
        #expect(unsent.preview?.url == "https://example.com/post")
        #expect(unsent.preview?.image?.id == "img_1")

        let api = FakeAPI()
        api.unsentMessages = [unsent]
        let store = MessagesStore(chatID: 3, backend: api, currentUserID: "user_me")
        await store.loadUnsent(api)
        #expect(store.data.first?.preview == unsent.preview)
    }

    @Test("Merging a server echo keeps the preview when the echo omits it")
    func mergePreservesPreview() throws {
        let preview = try decoder.decode(LinkPreview.self, from: Data(previewJSON.utf8))
        let item = MessageItem(
            id: -1,
            clientMessageId: "client-1",
            content: "https://example.com/post",
            date: "",
            me: true,
            preview: preview
        )
        let echo = DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: 12,
                chatId: 3,
                clientMessageId: "client-1",
                content: "https://example.com/post",
                authorId: "user_me",
                timestamp: 1_700_000_000_000,
                createdAt: Date(timeIntervalSince1970: 1_700_000_000)
            )
        )
        #expect(item.merging(echo, currentUserID: "user_me").preview == preview)
    }

    @Test("A malformed preview does not drop the message")
    func malformedPreviewIsIgnored() throws {
        let json = """
        {
          "id": 7,
          "chat_id": 3,
          "content": "hello",
          "author_id": "user_1",
          "timestamp": 1700000000000,
          "created_at": "2023-11-14T22:13:20Z",
          "attachments": [],
          "preview": "not-an-object"
        }
        """
        let message = try decoder.decode(DecryptedMessageWithReply.self, from: Data(json.utf8))
        #expect(message.id == 7)
        #expect(message.content == "hello")
        #expect(message.preview == nil)
    }
}
