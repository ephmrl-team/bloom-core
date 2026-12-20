//
//  InvariantStateMachine.swift
//  Bloom
//

@testable import BloomCore
import Foundation

@MainActor
final class InvariantStateMachine {
    enum Operation: CaseIterable {
        case load
        case loadOlder
        case send
        case sendEchoBefore
        case sendEchoAfter
        case sendAttachments
        case receiveNew
        case duplicateEcho
        case applySeen
        case delete
        case setTyping
        case sync
        case retry
    }

    enum EchoTiming {
        case none
        case before
        case after
    }

    static let me = "user_me"
    static let peer = "user_1"
    static let attachment = MediaAttachment(
        id: "media-1",
        kind: "image",
        name: "photo.jpg",
        mimeType: "image/jpeg",
        size: 100,
        fileUrl: "https://example.com/photo",
        encryptedSize: 120,
        chunkSize: 1 << 20
    )

    let store: MessagesStore
    let api: FakeAPI
    var rng: SeededGenerator
    var nextMessageID = 1000
    var nextOlderID = 900
    var reservedIDs: [String: Int] = [:]
    var failSends = false
    private var counts: [Operation: Int] = [:]

    init(seed: UInt64) {
        let api = FakeAPI()
        self.api = api
        store = MessagesStore(chatID: 1, backend: api, currentUserID: Self.me, retryDelayMilliseconds: 0)
        rng = SeededGenerator(seed: seed)
        api.sendHandler = { [weak self] content, clientID, _ in
            guard let self else { throw StubError() }
            return try self.sendResponse(content: content, clientID: clientID)
        }
    }

    func step() async {
        let operations = Operation.allCases
        let operation = operations[Int.random(in: 0 ..< operations.count, using: &rng)]
        counts[operation, default: 0] += 1
        api.syncResult = .success([])
        let before = metadataSnapshot(store)
        await perform(operation)
        assertStoreInvariants(store, before: before)
    }

    func count(for operation: Operation) -> Int {
        counts[operation, default: 0]
    }

    private func perform(_ operation: Operation) async {
        switch operation {
        case .receiveNew: receiveNew()
        case .duplicateEcho: duplicateEcho()
        case .applySeen: applySeen()
        case .setTyping: setTyping()
        default: await performAsync(operation)
        }
    }

    private func performAsync(_ operation: Operation) async {
        switch operation {
        case .load: await load()
        case .loadOlder: await loadOlder()
        case .send: await send(attachments: false, echoTiming: .none)
        case .sendEchoBefore: await send(attachments: false, echoTiming: .before)
        case .sendEchoAfter: await send(attachments: false, echoTiming: .after)
        case .sendAttachments: await send(attachments: true, echoTiming: .after)
        case .delete: await deleteMessage()
        case .sync: await sync()
        case .retry: await retryUnsent()
        default: break
        }
    }

    private func sendResponse(content: String, clientID: String) throws -> DecryptedMessageWithReply {
        if failSends {
            throw StubError()
        }
        let id = reservedIDs[clientID] ?? allocateID()
        reservedIDs[clientID] = id
        return Self.plainMessage(id: id, clientID: clientID, content: content, author: Self.me)
    }

    func reserveID(for clientID: String?) -> Int {
        guard let clientID else { return allocateID() }
        if let existing = reservedIDs[clientID] {
            return existing
        }
        let id = allocateID()
        reservedIDs[clientID] = id
        return id
    }

    func allocateID() -> Int {
        defer { nextMessageID += 1 }
        return nextMessageID
    }
}
