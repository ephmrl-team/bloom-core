//
//  BloomManagerPinTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Bloom manager pinning")
struct BloomManagerPinTests {
    private func chat(id: Int, pinned: Bool = false, pinnedAt: Date? = nil) -> ChatResponse {
        ChatResponse(
            rawChat: RawChat(
                id: id,
                members: nil,
                handshake: nil,
                title: nil,
                type: "direct",
                createdAt: Date(timeIntervalSince1970: TimeInterval(id)),
                isPinned: pinned,
                pinnedAt: pinnedAt
            )
        )
    }

    @Test("Pins a chat and moves it to the top")
    func pinsChat() async {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)
        manager.conversations = [chat(id: 1), chat(id: 2)]

        await manager.setChatPinned(chatID: 1, isPinned: true)

        #expect(api.pinRequests.map(\.chatID) == [1])
        #expect(api.pinRequests.first?.isPinned == true)
        #expect(manager.conversations.first?.id == 1)
        #expect(manager.conversations.first?.isPinned == true)
        #expect(manager.conversations.first?.pinnedAt != nil)
    }

    @Test("Unpins a chat and clears its pin date")
    func unpinsChat() async {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)
        manager.conversations = [
            chat(id: 1, pinned: true, pinnedAt: Date(timeIntervalSince1970: 100)),
            chat(id: 2),
        ]

        await manager.setChatPinned(chatID: 1, isPinned: false)

        #expect(api.pinRequests.first?.isPinned == false)
        #expect(manager.conversations.map(\.id) == [2, 1])
        #expect(manager.conversations.last?.isPinned == false)
        #expect(manager.conversations.last?.pinnedAt == nil)
    }

    @Test("Refuses to pin an eleventh chat")
    func enforcesPinLimit() async {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)
        let pinned = (1 ... 10).map {
            chat(id: $0, pinned: true, pinnedAt: Date(timeIntervalSince1970: TimeInterval($0)))
        }
        manager.conversations = pinned + [chat(id: 11)]

        await manager.setChatPinned(chatID: 11, isPinned: true)

        #expect(BloomManager.maxPinnedChats == 10)
        #expect(manager.isPinLimitReached)
        #expect(api.pinRequests.isEmpty)
        #expect(manager.conversations.first { $0.id == 11 }?.isPinned == false)
    }

    @Test("Allows repinning and unpinning at the limit")
    func allowsExistingPinAtLimit() async {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)
        manager.conversations = (1 ... 10).map {
            chat(id: $0, pinned: true, pinnedAt: Date(timeIntervalSince1970: TimeInterval($0)))
        }

        await manager.setChatPinned(chatID: 1, isPinned: true)
        await manager.setChatPinned(chatID: 1, isPinned: false)

        #expect(manager.isPinLimitReached == false)
        #expect(api.pinRequests.count == 2)
        #expect(manager.conversations.first { $0.id == 1 }?.isPinned == false)
    }

    @Test("Flags the limit when the backend reports it")
    func backendLimitError() async {
        let api = FakeAPI()
        api.pinError = NSError(
            domain: "test",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Pinned chat limit reached"]
        )
        let manager = BloomManager(backend: api)
        manager.conversations = [chat(id: 1)]

        await manager.setChatPinned(chatID: 1, isPinned: true)

        #expect(manager.isPinLimitReached)
        #expect(manager.conversations.first?.isPinned == false)
    }

    @Test("Leaves the chat unchanged on other backend errors")
    func backendOtherError() async {
        let api = FakeAPI()
        api.pinError = StubError()
        let manager = BloomManager(backend: api)
        manager.conversations = [chat(id: 1)]

        await manager.setChatPinned(chatID: 1, isPinned: true)

        #expect(manager.isPinLimitReached == false)
        #expect(manager.conversations.first?.isPinned == false)
    }
}
