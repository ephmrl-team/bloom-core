//
//  MessagesStore.swift
//  Bloom
//

import DequeModule
import Foundation
import Observation
import OSLog

@Observable
@MainActor
public final class MessagesStore {
    public var data: Deque<MessageItem> = []
    /// `data` grouped for the list. Kept in sync incrementally, so the view never groups in its body.
    public var rows: [MessageRow] = []
    public var hasMessages = false
    /// Bumped on every row change; `rowUpdates` is nil for a full rebuild.
    public var rowsRevision = 0
    public var rowUpdates: [MessageRow.Update]?
    public var removedRowIDs: [MessageRow.RowID] = []
    public var rowsStructureChanged = false
    public var rowsTypingMorph = false
    @ObservationIgnored var rowIndexByRenderID: [UUID: Int] = [:]
    @ObservationIgnored var pendingReplyPreviews: [Int: Set<UUID>] = [:]
    @ObservationIgnored var dataIndexByID: [Int: Int] = [:]
    @ObservationIgnored var clientIndexByID: [String: Int] = [:]
    @ObservationIgnored var lastIncomingID = 0
    public private(set) var appearingMessageIDs: Set<UUID> = []
    public var isLoading = false
    public var isLoadingOlder = false
    @ObservationIgnored var isSyncing = false
    public private(set) var isRetryingUnsent = false
    public var loadFailed = false
    public var hasMore = false
    public var lastSeenId = 0
    /// Lets the UI warm layout caches for an older page before it is published.
    @ObservationIgnored public var prepareOlderPage: (@MainActor ([MessageItem]) async -> Void)?

    public var chatID: Int
    public var chat: ChatResponse?
    let backend: (any BloomAPI)?
    let currentUserID: String
    let retryDelayMilliseconds: Int
    @ObservationIgnored var pendingRecipient: User?
    let onChatCreated: (@MainActor (Int, ChatResponse) -> Void)?
    let onMessageSent: (@MainActor (Int, DecryptedMessageWithReply) -> Void)?
    @ObservationIgnored var nextPendingID = -1
    @ObservationIgnored var pendingSeenIDs: Set<Int> = []
    @ObservationIgnored var sentSeenIDs: Set<Int> = []
    @ObservationIgnored var seenFlushTask: Task<Void, Never>?
    @ObservationIgnored var createChatTask: Task<Void, any Error>?
    @ObservationIgnored var pendingSendCount = 0
    @ObservationIgnored var linkPreviewTask: Task<Void, Never>?
    public private(set) var peerIsTyping = false
    public internal(set) var peerIsRecording = false
    @ObservationIgnored var typingRenderID: UUID?
    @ObservationIgnored var typingRemovalTask: Task<Void, Never>?
    public var replyTarget: MessageItem?
    /// Pending rows whose send has not confirmed; retried when the connection returns.
    public private(set) var unsentMessageIDs: Set<Int> = []
    @ObservationIgnored var unsentServerIDs: [Int: Int64] = [:]
    @ObservationIgnored public var onDraftChanged: ((Int, String?) -> Void)?
    /// The root of the thread currently open over the feed; nil while the feed is showing.
    public var threadRootID: Int?
    public static let typingItemID = Int.min

    public init(
        chatID: Int,
        chat: ChatResponse? = nil,
        pendingRecipient: User? = nil,
        backend: any BloomAPI,
        currentUserID: String,
        retryDelayMilliseconds: Int = MessagesStore.sendRetryDelay,
        onChatCreated: (@MainActor (Int, ChatResponse) -> Void)? = nil,
        onMessageSent: (@MainActor (Int, DecryptedMessageWithReply) -> Void)? = nil
    ) {
        self.chatID = chatID
        self.chat = chat
        self.pendingRecipient = pendingRecipient
        self.backend = backend
        self.currentUserID = currentUserID
        self.retryDelayMilliseconds = retryDelayMilliseconds
        self.onChatCreated = onChatCreated
        self.onMessageSent = onMessageSent
    }

    /// Empty store for previews.
    public init() {
        chatID = 0
        chat = nil
        pendingRecipient = nil
        backend = nil
        currentUserID = ""
        retryDelayMilliseconds = 0
        onChatCreated = nil
        onMessageSent = nil
    }

    public func receive(_ message: DecryptedMessageWithReply) {
        guard message.chatId == chatID else { return }
        if resolveOwnEcho(message) {
            return
        }
        if let index = dataIndexByID[message.id] {
            replaceItem(at: index, with: data[index].merging(message, currentUserID: currentUserID))
            noteSeen(message)
            markIncomingAsSeen()
            return
        }
        if morphTyping(into: message) {
            return
        }
        appendItem(MessageItem(message, currentUserID: currentUserID))
        noteSeen(message)
        markIncomingAsSeen()
    }

    private func resolveOwnEcho(_ message: DecryptedMessageWithReply) -> Bool {
        // Match by client id alone: the pending row is ours, and a server echo carrying its
        // client id is that same send even if the author id is missing or mapped differently.
        guard let clientMessageId = message.clientMessageId, !clientMessageId.isEmpty,
              let index = clientIndexByID[clientMessageId], data[index].id < 0
        else { return false }
        // Keep the pending bubble's identity: replacing it in place keeps the cell that is
        // already playing the send reveal, and the appearing flag must survive the echo.
        let pending = data[index]
        replaceItem(at: index, with: pending.merging(message, currentUserID: currentUserID))
        clearUnsent(pending.id)
        noteSeen(message)
        markIncomingAsSeen()
        ensureConfirmedOrder()
        return true
    }

    public func beginReply(_ item: MessageItem) {
        replyTarget = item
    }

    public func cancelReply() {
        replyTarget = nil
    }

    /// The peer sent while their typing bubble was on screen: keep that bubble's identity and
    /// let the cell morph its content into the message instead of deleting and inserting.
    private func morphTyping(into message: DecryptedMessageWithReply) -> Bool {
        guard message.authorId != currentUserID,
              let index = dataIndexByID[Self.typingItemID], data[index].isTyping
        else { return false }
        let renderID = data[index].renderID
        typingRemovalTask?.cancel()
        typingRemovalTask = nil
        peerIsTyping = false
        peerIsRecording = false
        typingRenderID = nil
        clearAppearing(renderID)
        replaceItem(at: index, with: MessageItem(message, currentUserID: currentUserID, renderID: renderID))
        noteSeen(message)
        markIncomingAsSeen()
        return true
    }

    public func didShowMessage(_ id: UUID) {
        appearingMessageIDs.remove(id)
    }

    public func markAppearing(_ id: UUID) {
        appearingMessageIDs.insert(id)
    }

    public func clearAppearing(_ id: UUID) {
        appearingMessageIDs.remove(id)
    }

    func markUnsent(_ id: Int, serverID: Int64? = nil) {
        unsentMessageIDs.insert(id)
        if let serverID {
            unsentServerIDs[id] = serverID
        }
    }

    func clearUnsent(_ id: Int) {
        unsentMessageIDs.remove(id)
        unsentServerIDs[id] = nil
    }

    func clearUnsent(_ ids: Set<Int>) {
        unsentMessageIDs.subtract(ids)
        for id in ids {
            unsentServerIDs[id] = nil
        }
    }

    public func isUnsent(_ item: MessageItem) -> Bool {
        unsentMessageIDs.contains(item.id)
    }

    public func unsentServerID(for id: Int) -> Int64? {
        unsentServerIDs[id]
    }

    func setRetryingUnsent(_ value: Bool) {
        isRetryingUnsent = value
    }

    func setPeerTypingState(_ value: Bool) {
        peerIsTyping = value
    }
}
