//
//  InvariantStateMachine+Operations.swift
//  Bloom
//

@testable import BloomCore
import Foundation

@MainActor
extension InvariantStateMachine {
    func send(attachments: Bool, echoTiming: EchoTiming) async {
        failSends = rng.bool(probability: 0.15)
        let beforeIDs = Set(store.data.map(\.renderID))
        let text = "text-\(nextMessageID)"
        let task = makeSendTask(attachments: attachments, text: text)
        guard !failSends else {
            _ = await task.value
            failSends = false
            return
        }
        guard let pending = store.data.first(where: { !beforeIDs.contains($0.renderID) }) else {
            _ = await task.value
            return
        }
        let id = reserveID(for: pending.clientMessageId)
        if echoTiming == .before {
            store.receive(echo(id: id, pending: pending, text: text))
        }
        _ = await task.value
        if echoTiming == .after {
            store.receive(echo(id: id, pending: pending, text: text))
        }
    }

    private func makeSendTask(attachments: Bool, text: String) -> Task<Bool, Never> {
        attachments
            ? store.send(attachments: [Self.attachment], caption: text)
            : store.send(text)
    }

    private func echo(id: Int, pending: MessageItem, text: String) -> DecryptedMessageWithReply {
        Self.plainMessage(id: id, clientID: pending.clientMessageId, content: text, author: Self.me)
    }

    func load() async {
        let snapshot = store.data.filter { $0.id > 0 }.sorted { $0.id < $1.id }
        let cached = Array(snapshot.suffix(3)).map(Self.plainMessage(from:))
        let id = allocateID()
        let author = rng.bool() ? Self.me : Self.peer
        let newMessage = makeMessage(id: id, author: author, clientID: nil, withMetadata: rng.bool(probability: 0.5))
        let latest = Array(snapshot.suffix(8)).map(Self.plainMessage(from:)) + [newMessage]
        api.messagesPages = [.success(cached), .success(latest)]
        api.syncResult = .success([])
        await store.load()
    }

    func loadOlder() async {
        store.hasMore = true
        let count = Int.random(in: 1 ... 3, using: &rng)
        var page: [DecryptedMessageWithReply] = []
        for _ in 0 ..< count {
            nextOlderID -= 1
            let author = rng.bool() ? Self.me : Self.peer
            page.append(Self.plainMessage(
                id: nextOlderID, clientID: "old-\(nextOlderID)", content: "old", author: author
            ))
        }
        page.sort { $0.id < $1.id }
        api.messagesPages = [.success(page)]
        await store.loadOlder()
    }

    func receiveNew() {
        let id = allocateID()
        let author = rng.bool() ? Self.me : Self.peer
        let clientID = rng.bool() ? "server-\(id)" : nil
        let message = makeMessage(
            id: id, author: author, clientID: clientID, withMetadata: rng.bool(probability: 0.5)
        )
        store.receive(message)
    }

    func duplicateEcho() {
        let confirmed = store.data.filter { $0.id > 0 }
        guard let item = confirmed.randomElement(using: &rng) else { return }
        let author = item.me ? Self.me : Self.peer
        let echo = Self.plainMessage(
            id: item.id, clientID: item.clientMessageId, content: item.content, author: author
        )
        store.receive(echo)
    }

    func applySeen() {
        let unseen = store.data.filter { $0.me && $0.id > 0 && $0.id > store.lastSeenId }.map(\.id)
        let target = unseen.randomElement(using: &rng) ?? store.lastSeenId + 1
        let event = MessageSeenEvent(
            type: "message.seen",
            userId: Self.peer,
            chatId: 1,
            seenAt: Date(timeIntervalSince1970: 1_700_000_500 + Double(target)),
            lastReadMessageId: target,
            messages: [target]
        )
        store.applySeen(event)
    }

    func deleteMessage() async {
        let candidates = store.data.filter { !$0.isTyping }.map(\.id)
        let id = candidates.randomElement(using: &rng) ?? 1
        _ = await store.deleteMessage(id)
    }

    func setTyping() {
        if rng.bool() {
            store.setPeerTyping(true)
            return
        }
        store.setPeerTyping(false)
        if store.data.contains(where: \.isTyping) {
            store.setPeerTyping(true)
        }
    }

    func sync() async {
        let hasConfirmed = store.data.contains { $0.id > 0 }
        if hasConfirmed, rng.bool() {
            let id = allocateID()
            let author = rng.bool() ? Self.me : Self.peer
            let message = makeMessage(
                id: id, author: author, clientID: nil, withMetadata: rng.bool(probability: 0.5)
            )
            api.syncResult = .success([message])
        } else {
            api.syncResult = .success([])
        }
        await store.sync()
    }

    func retryUnsent() async {
        failSends = false
        await store.retryUnsentMessages()
    }

    private func randomConfirmed() -> MessageItem? {
        let confirmed = store.data.filter { $0.id > 0 }
        return confirmed.isEmpty ? nil : confirmed.randomElement(using: &rng)
    }

    private func makeMessage(
        id: Int,
        author: String,
        clientID: String?,
        withMetadata: Bool
    ) -> DecryptedMessageWithReply {
        let parent = withMetadata ? randomConfirmed() : nil
        let date = Date(timeIntervalSince1970: 1_700_000_000 + Double(id))
        let message = DecryptedMessage(
            id: id,
            chatId: 1,
            clientMessageId: clientID,
            threadRootId: parent.map { $0.threadRootID ?? $0.id },
            content: "msg-\(id)",
            authorId: author,
            timestamp: Int64(1_700_000_000 + id),
            createdAt: date,
            attachments: withMetadata ? [Self.attachment] : []
        )
        return DecryptedMessageWithReply(message: message, replyTo: parent.map(Self.replyParent(from:)))
    }

    static func plainMessage(
        id: Int,
        clientID: String?,
        content: String,
        author: String
    ) -> DecryptedMessageWithReply {
        let date = Date(timeIntervalSince1970: 1_700_000_000 + Double(id))
        return DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: id,
                chatId: 1,
                clientMessageId: clientID,
                content: content,
                authorId: author,
                timestamp: Int64(1_700_000_000 + id),
                createdAt: date
            )
        )
    }

    static func plainMessage(from item: MessageItem) -> DecryptedMessageWithReply {
        plainMessage(
            id: item.id,
            clientID: item.clientMessageId,
            content: item.content,
            author: item.me ? me : peer
        )
    }

    static func replyParent(from item: MessageItem) -> DecryptedMessage {
        let date = Date(timeIntervalSince1970: 1_700_000_000 + Double(item.id))
        return DecryptedMessage(
            id: item.id,
            chatId: 1,
            threadRootId: item.threadRootID,
            content: item.content,
            authorId: item.me ? me : peer,
            timestamp: Int64(1_700_000_000 + item.id),
            createdAt: date
        )
    }
}
