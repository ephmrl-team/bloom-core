//
//  LinkPreviewIntegrationTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Async link previews")
struct LinkPreviewIntegrationTests {
    private let decoder = JSONDecoder.bloomDecoder

    @Test("Decodes async link preview states")
    func decodesState() throws {
        let json = """
        {
          "chat_id": 7,
          "url": "https://example.com/post",
          "status": "fetching_image",
          "preview": { "url": "https://example.com/post", "title": "Example" },
          "error": null
        }
        """
        let state = try decoder.decode(LinkPreviewState.self, from: Data(json.utf8))
        #expect(state.chatId == 7)
        #expect(state.url == "https://example.com/post")
        #expect(state.status == .fetchingImage)
        #expect(state.preview?.title == "Example")
    }

    @Test("Treats an unknown preview status as failed")
    func unknownStatusFails() throws {
        let json = """
        { "chat_id": 3, "status": "something_new", "preview": "broken" }
        """
        let state = try decoder.decode(LinkPreviewState.self, from: Data(json.utf8))
        #expect(state.status == .failed)
        #expect(state.preview == nil)
    }

    @Test("Composer typing updates the preview for its chat")
    func storeUpdatesPreview() async {
        let api = FakeAPI()
        let store = MessagesStore(chatID: 3, backend: api, currentUserID: "user_me")

        store.updateLinkPreview("https://example.com/post")

        #expect(await eventually { api.linkPreviewUpdates.count == 1 })
        #expect(api.linkPreviewUpdates.first?.chatID == 3)
        #expect(api.linkPreviewUpdates.first?.text == "https://example.com/post")
    }

    @Test("Send starts the preview without waiting for it")
    func sendStartsPreview() async {
        let api = FakeAPI()
        api.linkPreviewResult = .success(
            LinkPreviewState(chatId: 1, url: "https://example.com/post", status: .fetching)
        )
        api.sendHandler = { content, _, _ in
            #expect(api.linkPreviewUpdates.count == 1)
            return Fixtures.message(id: 10, content: content)
        }
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")

        let task = store.send("look https://example.com/post")

        #expect(await task.value)
        #expect(api.linkPreviewUpdates.first?.chatID == 1)
        #expect(api.linkPreviewUpdates.first?.text == "look https://example.com/post")
    }

    @Test("Each send retry starts the preview again")
    func retryStartsPreviewAgain() async {
        let api = FakeAPI()
        api.sendResult = .failure(StubError())
        let store = MessagesStore(
            chatID: 1,
            backend: api,
            currentUserID: "user_me",
            retryDelayMilliseconds: 0
        )

        let task = store.send("https://example.com/post")
        #expect(await task.value == false)

        #expect(api.linkPreviewUpdates.count == MessagesStore.sendAttempts)
    }

    @Test("Pending chat creation happens before preview update")
    func pendingChatStartsPreviewAfterCreate() async {
        let api = FakeAPI()
        let chat = ChatResponse(
            rawChat: RawChat(
                id: 2,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                isMuted: nil
            )
        )
        api.createChatResult = .success(chat)
        api.sendResult = .success(Fixtures.message(id: 50))
        let store = MessagesStore(
            chatID: -1,
            pendingRecipient: Fixtures.user("user_1", name: "Ann"),
            backend: api,
            currentUserID: "user_me"
        )

        let task = store.send("https://example.com/post")
        #expect(await task.value)
        #expect(api.linkPreviewUpdates.first?.chatID == 2)
    }

    @Test("Attachment captions do not update a preview")
    func attachmentSkipsPreviewUpdate() async {
        let api = FakeAPI()
        api.sendResult = .success(Fixtures.message(id: 51))
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me")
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

        let task = store.send(attachments: [attachment], caption: "https://example.com/post")
        #expect(await task.value)
        #expect(api.linkPreviewUpdates.isEmpty)
    }

    @Test("Manager keeps listener preview state and clears it on logout")
    func managerTracksPreviewState() async throws {
        let api = FakeAPI()
        api.loginData = try Fixtures.userJSON(Fixtures.user())
        let manager = BloomManager(backend: api)
        _ = await manager.loginUser(recoveryKey: "key")
        let state = LinkPreviewState(chatId: 3, url: "https://example.com", status: .fetching)

        api.onLinkPreviewUpdate?(state)

        #expect(manager.linkPreviewStates[3] == state)
        #expect(manager.linkPreviewState(chatID: 3) == state)

        api.onLinkPreviewUpdate?(LinkPreviewState(chatId: 3, status: .idle))
        #expect(manager.linkPreviewStates[3] == nil)

        api.onLinkPreviewUpdate?(state)
        await manager.logout()
        #expect(manager.linkPreviewStates.isEmpty)
    }
}
