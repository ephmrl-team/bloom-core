//
//  FakeAPI.swift
//  Bloom
//

@testable import BloomCore
import Foundation

struct StubError: Error {}

struct SentMessage {
    let chatID: Int
    let content: String
    let replyToID: Int
}

struct SentAttachmentMessage {
    let chatID: Int
    let content: String
    let attachments: [MediaAttachment]
    let clientMessageID: String
    let replyToID: Int
}

@MainActor
final class FakeAPI: BloomAPI {
    var onChatsUpdate: (@MainActor ([ChatResponse]) -> Void)?
    var onUserUpdate: (@MainActor (User) -> Void)?
    var onConnectionUpdate: (@MainActor (Bool) -> Void)?
    var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)?
    var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)?
    var onMessagesDeleted: (@MainActor (MessageDeletedEvent) -> Void)?
    var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)?
    var onLinkPreviewUpdate: (@MainActor (LinkPreviewState) -> Void)?
    var onRecordingUpdate: (@MainActor (RecordingUpdateEvent) -> Void)?
    var onMediaProgress: (@MainActor (MediaProgressEvent) -> Void)?
    var isConnected = true

    var initializeError: Error?
    var pauseInitialize = false
    var pinError: Error?
    var sendHandler: (@MainActor (String, String, Int) throws -> DecryptedMessageWithReply)?
    var restoreUser: User?
    var restoreError: Error?
    var registerResult: (recoveryPhrase: String?, user: User)?
    var loginUser: User?
    var messagesResult: Result<[DecryptedMessageWithReply], Error>?
    var unsentMessages: [UnsentMessage] = []
    var messagesPages: [Result<[DecryptedMessageWithReply], Error>] = []
    var syncResult: Result<[DecryptedMessageWithReply], Error>?
    var threadResult: Result<[DecryptedMessageWithReply], Error>?
    var sendResult: Result<DecryptedMessageWithReply, Error>?
    var searchResult: Result<[User], Error>?
    var userResult: Result<User, Error>?
    var editUserResult: Result<User, Error>?
    var createChatResult: Result<ChatResponse, Error>?
    var deleteAccountError: Error?
    var savedKey: String?
    var linkPreviewResult: Result<LinkPreviewState, Error>?
    var linkPreviewUpdates: [(chatID: Int, text: String)] = []
    var linkPreviewGets: [Int] = []
    var linkPreviewCancels: [Int] = []

    private(set) var initializeCount = 0
    private var initializeWaiters: [CheckedContinuation<Void, Never>] = []
    var pinRequests: [(chatID: Int, isPinned: Bool)] = []
    private(set) var syncStartCount = 0
    private(set) var syncStopCount = 0
    private(set) var userUpdateStartCount = 0
    private(set) var userUpdateStopCount = 0
    private(set) var clearedCredentials = false
    private(set) var clearedRecoveryKey = false
    private(set) var deletedAccount = false
    private(set) var sentMessages: [SentMessage] = []
    var sentAttachmentMessages: [SentAttachmentMessage] = []
    var messageChatIDs: [Int: Int] = [:]
    private(set) var createChatCount = 0
    private(set) var messageRequests: [(beforeID: Int, sourceType: String)] = []
    struct ThreadRequest {
        let chatID: Int
        let messageID: Int
        let beforeID: Int
        let afterID: Int
        let count: Int

        init(_ page: ThreadPage) {
            chatID = page.chatID
            messageID = page.messageID
            beforeID = page.beforeID
            afterID = page.afterID
            count = page.count
        }
    }

    private(set) var threadRequests: [ThreadRequest] = []
    private(set) var seenMessages: [(chatID: Int, messageIDs: [Int])] = []
    private(set) var deletionSyncChatIDs: [Int] = []
    private(set) var loginKeys: [String] = []
    private(set) var searchQueries: [String] = []

    func initialize() async throws {
        initializeCount += 1
        if pauseInitialize {
            await withCheckedContinuation { continuation in
                initializeWaiters.append(continuation)
            }
        }
        if let initializeError {
            throw initializeError
        }
    }

    func releaseInitialize() {
        pauseInitialize = false
        let waiters = initializeWaiters
        initializeWaiters.removeAll()
        for waiter in waiters {
            waiter.resume()
        }
    }

    func restoreSession() throws -> User? {
        if let restoreError {
            throw restoreError
        }
        return restoreUser
    }

    func register() async throws -> (recoveryPhrase: String?, user: User) {
        guard let registerResult else { throw StubError() }
        return registerResult
    }

    func login(recoveryKey: String) async throws -> User {
        loginKeys.append(recoveryKey)
        guard let loginUser else { throw StubError() }
        return loginUser
    }

    func messages(chatID: Int, beforeID: Int, sourceType: String) async throws -> [DecryptedMessageWithReply] {
        messageRequests.append((beforeID, sourceType))
        if !messagesPages.isEmpty {
            return try messagesPages.removeFirst().get()
        }
        guard let messagesResult else { throw StubError() }
        return try messagesResult.get()
    }

    func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply] {
        guard let syncResult else { throw StubError() }
        return try syncResult.get()
    }

    func syncMessageDeletions(chatID: Int) async throws {
        deletionSyncChatIDs.append(chatID)
    }

    func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply] {
        threadRequests.append(ThreadRequest(page))
        guard let threadResult else { throw StubError() }
        return try threadResult.get()
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        seenMessages.append((chatID, messageIDs))
    }

    func sendMessage(
        chatID: Int,
        content: String,
        clientMessageID: String,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply {
        sentMessages.append(SentMessage(chatID: chatID, content: content, replyToID: replyToID))
        if let sendHandler {
            return try sendHandler(content, clientMessageID, replyToID)
        }
        guard let sendResult else { throw StubError() }
        return try sendResult.get()
    }

    func openChat(chatID _: Int) async throws {}

    func closeChat(chatID _: Int) async throws {}

    func startTyping(chatID _: Int) async throws {}

    func stopTyping(chatID _: Int) async throws {}

    func searchUsers(query: String) async throws -> [User] {
        searchQueries.append(query)
        guard let searchResult else { throw StubError() }
        return try searchResult.get()
    }

    func createChat(with user: User) async throws -> ChatResponse {
        createChatCount += 1
        guard let createChatResult else { throw StubError() }
        return try createChatResult.get()
    }

    func deleteAccount() async throws {
        if let deleteAccountError {
            throw deleteAccountError
        }
        deletedAccount = true
    }

    func savedRecoveryKey() -> String? {
        savedKey
    }

    func clearCredentials() {
        clearedCredentials = true
        savedKey = nil
        restoreUser = nil
    }

    func clearRecoveryKey() {
        clearedRecoveryKey = true
        savedKey = nil
    }

    func startSync() {
        syncStartCount += 1
    }

    func stopSync() {
        syncStopCount += 1
    }

    func startUserUpdates() {
        userUpdateStartCount += 1
    }

    func stopUserUpdates() {
        userUpdateStopCount += 1
    }
}
