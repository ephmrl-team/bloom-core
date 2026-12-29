//
//  MessagesStore+Send.swift
//  Bloom
//

import DequeModule
import Foundation
import OSLog

@MainActor
public extension MessagesStore {
    nonisolated static func formatted(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    @discardableResult
    func send(_ text: String, asReply: Bool = true) -> Task<Bool, Never> {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, let backend else { return Task { false } }

        let pendingID = nextPendingID
        nextPendingID -= 1
        let item = pendingMessage(body, id: pendingID, asReply: asReply)
        markAppearing(item.renderID)
        appendItem(item)

        pendingSendCount += 1
        return Task {
            defer { pendingSendCount -= 1 }
            return await deliver(item, backend: backend)
        }
    }

    private func pendingMessage(_ body: String, id: Int, asReply: Bool) -> MessageItem {
        guard asReply else {
            return MessageItem(
                id: id,
                clientMessageId: UUID().uuidString,
                content: body,
                date: Self.formatted(.now),
                me: true
            )
        }
        return replyPendingMessage(body, id: id)
    }

    private func replyPendingMessage(_ body: String, id: Int) -> MessageItem {
        let target = replyTarget
        replyTarget = nil
        // A reply joins the target's flat thread. Typing in an open thread without a target
        // answers the thread root, so the message lands in the thread that is already open.
        let targetID = target.flatMap { $0.id > 0 ? $0.id : nil }
        let rootID = targetID.map { threadRoot(for: $0) } ?? threadRootID
        let replyToID = targetID ?? threadRootID
        let rootItem = rootID.flatMap { message(withID: $0) }
        let preview = targetID == nil
            ? (replyToID == rootID ? rootItem.map(Self.replyPreview(for:)) : nil)
            : target.map(Self.replyPreview(for:))
        return MessageItem(
            id: id,
            clientMessageId: UUID().uuidString,
            content: body,
            date: Self.formatted(.now),
            me: true,
            replyToID: replyToID,
            replyPreview: preview,
            threadRootID: rootID
        )
    }

    internal func deliver(_ item: MessageItem, backend: any BloomAPI) async -> Bool {
        do {
            try await createPendingChatIfNeeded(backend)
        } catch {
            await finishSendFailure(item, error: error)
            return false
        }
        return await deliverMessage(item, backend: backend)
    }

    /// A lost response must not erase a bubble the server already stored: retry with the same
    /// client id (the backend dedupes on it) and keep the row on screen if every attempt fails.
    private func deliverMessage(_ item: MessageItem, backend: any BloomAPI) async -> Bool {
        let parentID = item.replyToID ?? -1
        for attempt in 0 ..< Self.sendAttempts {
            guard dataIndexByID[item.id] != nil else { return true }
            if item.attachments.isEmpty {
                await updateLinkPreviewForSend(item.content, backend: backend)
            }
            do {
                let message = try await sendMessage(
                    item,
                    backend: backend,
                    replyToID: parentID > 0 ? parentID : -1
                )
                resolvePending(item, message: message)
                clearUnsent(item.id)
                onMessageSent?(chatID, message)
                return true
            } catch {
                guard attempt + 1 < Self.sendAttempts else {
                    await finishSendFailure(item, error: error)
                    return false
                }
                await waitBeforeRetry(attempt)
            }
        }
        return false
    }

    private func waitBeforeRetry(_ attempt: Int) async {
        guard retryDelayMilliseconds > 0 else { return }
        let delay = retryDelayMilliseconds * (attempt + 1)
        try? await Task.sleep(for: .milliseconds(delay))
    }

    private func finishSendFailure(_ item: MessageItem, error: any Error) async {
        // The row stays: the server may have stored the message even though its response was
        // lost. The echo or a sync resolves it; until then the bubble keeps its sending pill.
        markUnsent(item.id)
        Logger.bloom.error("message send failed: \(error, privacy: .private)")
        await sync()
    }

    /// Resends rows a failed send left on screen, reusing each row's client id.
    func retryUnsentMessages() async {
        guard !isRetryingUnsent, !unsentMessageIDs.isEmpty else { return }
        setRetryingUnsent(true)
        defer { setRetryingUnsent(false) }
        // Retry in display order so server ids assigned in order keep the confirmed list sorted.
        let pendingIDs = unsentMessageIDs.sorted {
            (dataIndexByID[$0] ?? Int.max) < (dataIndexByID[$1] ?? Int.max)
        }
        for id in pendingIDs {
            guard let item = message(withID: id) else {
                clearUnsent(id)
                continue
            }
            _ = await resendUnsent(item)
        }
    }

    static let sendAttempts = 3
    static let sendRetryDelay = 400

    /// The loaded root of `id`'s flat thread. Walks `reply_to` so a stale
    /// immediate-parent `threadRootID` cannot open a second thread.
    func threadRoot(for id: Int) -> Int {
        var current = id
        var seen = Set<Int>()
        while seen.insert(current).inserted, let item = message(withID: current) {
            guard let parent = item.replyToID, parent != current else {
                return item.threadRootID ?? current
            }
            guard dataIndexByID[parent] != nil else {
                return item.threadRootID ?? parent
            }
            current = parent
        }
        return current
    }

    private func createPendingChatIfNeeded(_ backend: any BloomAPI) async throws {
        if let task = createChatTask {
            try await task.value
            return
        }
        guard chatID < 0, let recipient = pendingRecipient else { return }
        let task = Task<Void, any Error> {
            let created = try await backend.createChat(with: recipient)
            let oldID = chatID
            chatID = created.id
            chat = created
            pendingRecipient = nil
            onChatCreated?(oldID, created)
        }
        createChatTask = task
        defer { createChatTask = nil }
        try await task.value
    }

    func resolvePending(_ item: MessageItem, message: DecryptedMessageWithReply) {
        let pendingIndex = dataIndexByID[item.id]
            ?? item.clientMessageId.flatMap { clientIndexByID[$0] }
            .flatMap { data.indices.contains($0) && data[$0].id < 0 ? $0 : nil }
        let existingIndex = dataIndexByID[message.id]
        clearUnsent(item.id)
        defer {
            noteSeen(message)
            ensureConfirmedOrder()
        }
        // The WebSocket echo can land before this HTTP response. It is already in `data`, but it
        // was built without the pending fallbacks. Merge those in and keep the bubble the user
        // already sees, so a reply never loses its root or quote when the response lands.
        if let existingIndex {
            mergeEcho(at: existingIndex, pending: pendingIndex, item: item, message: message)
            return
        }
        guard let pendingIndex else { return }
        replaceItem(
            at: pendingIndex,
            with: data[pendingIndex].merging(message, currentUserID: currentUserID)
        )
    }

    /// The echo can land before the HTTP response: keep the bubble already on screen and merge
    /// the pending fallbacks into it instead of replacing it.
    private func mergeEcho(
        at existingIndex: Int,
        pending pendingIndex: Int?,
        item: MessageItem,
        message: DecryptedMessageWithReply
    ) {
        let existing = data[existingIndex]
        guard let pendingIndex, pendingIndex != existingIndex else {
            replaceItem(
                at: existingIndex,
                with: existing.merging(message, currentUserID: currentUserID, fallback: item)
            )
            return
        }
        let merged = item.merging(message, currentUserID: currentUserID, fallback: existing)
        replaceItem(at: pendingIndex, with: merged)
        removeItem(at: existingIndex)
        if existing.renderID != merged.renderID {
            clearAppearing(existing.renderID)
        }
    }

    /// A sync can return the message a lost send already stored: adopt the pending row instead
    /// of appending a duplicate, keeping its local quote and thread fallbacks.
    func adoptPending(for message: DecryptedMessageWithReply, in items: inout [MessageItem]) -> Bool {
        guard let clientID = message.clientMessageId,
              let index = items.firstIndex(where: { $0.id < 0 && $0.clientMessageId == clientID })
        else { return false }
        let pending = items[index]
        items[index] = pending.merging(message, currentUserID: currentUserID)
        clearUnsent(pending.id)
        return true
    }

    /// The server marks a message as read by the other side; the bubble shows the tick.
    func noteSeen(_ message: DecryptedMessageWithReply) {
        guard message.seen != nil else { return }
        lastSeenId = max(lastSeenId, message.id)
    }
}
