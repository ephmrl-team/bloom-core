//
//  BloomAPI.swift
//  Bloom
//

import Foundation

@MainActor
public protocol BloomAPI: AnyObject {
    var onChatsUpdate: (@MainActor (Data) -> Void)? { get set }
    var onUserUpdate: (@MainActor (User) -> Void)? { get set }
    var onConnectionUpdate: (@MainActor (Bool) -> Void)? { get set }
    var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)? { get set }
    var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)? { get set }
    var onMessagesDeleted: (@MainActor (MessageDeletedEvent) -> Void)? { get set }
    var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)? { get set }
    var isConnected: Bool { get }
    func bloomRootMemory() async -> BloomRootMemory
    func bloomRootLogURL() -> URL?

    func initialize() async throws
    func restoreSession() async throws -> Data?
    func register() async throws -> (recoveryPhrase: String?, userJSON: Data)
    func login(recoveryKey: String) async throws -> Data
    func messages(chatID: Int, beforeID: Int, sourceType: String) async throws -> [DecryptedMessageWithReply]
    func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply]
    func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply]
    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws
    func sendMessage(
        chatID: Int,
        content: String,
        clientMessageID: String,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply
    func sendMessageWithAttachments(_ request: AttachmentMessageRequest) async throws -> DecryptedMessageWithReply
    func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent
    func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent
    func getDraft(chatID: Int) async throws -> Draft
    func saveDraft(chatID: Int, content: String) async throws -> Draft
    func deleteDraft(chatID: Int) async throws
    func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage]
    func deleteUnsentMessage(id: Int64) async throws
    func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply
    func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult
    func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment
    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String
    ) async throws -> MediaDownloadResult
    func deleteMediaFile(uploadID: Int64) async throws
    func deleteMediaAttachment(_ attachment: MediaAttachment) async throws
    func getMediaQuota() async throws -> MediaQuota
    func listMediaFiles(limit: Int, beforeID: Int64) async throws -> MediaFileList
    func uploadAvatar(data: Data, contentType: String) async throws -> User
    func userByUsername(_ username: String) async throws -> User
    func openChat(chatID: Int) async throws
    func closeChat(chatID: Int) async throws
    func startTyping(chatID: Int) async throws
    func stopTyping(chatID: Int) async throws
    func searchUsers(query: String) async throws -> [User]
    func user(id: String) async throws -> User
    func editUser(_ request: EditRequest) async throws -> User
    func freshUser(id: String) async throws -> User
    func createChat(with user: User) async throws -> ChatResponse
    func setChatMuted(chatID: Int, isMuted: Bool) async throws
    func setChatPinned(chatID: Int, isPinned: Bool) async throws
    func blockUser(id: String) async throws
    func unblockUser(id: String) async throws
    func isUserBlocked(id: String) async throws -> Bool
    func reportUser(id: String, reason: String) async throws
    func deleteAccount() async throws
    func savedRecoveryKey() -> String?
    func recoveryPhrase() -> String?
    var recoveryKeySaveFailed: Bool { get }
    func clearRecoveryKeySaveFailure()
    func clearCredentials()
    func clearRecoveryKey()
    func registerPushToken(token: String, environment: String) async throws
    func unregisterPushToken(token: String) async throws

    func startSync()
    func stopSync()
    func freeMemory()
    func startUserUpdates()
    func stopUserUpdates()
}

public extension BloomAPI {
    var recoveryKeySaveFailed: Bool {
        false
    }

    func clearRecoveryKeySaveFailure() {}

    func bloomRootMemory() async -> BloomRootMemory {
        .zero
    }

    func bloomRootLogURL() -> URL? {
        nil
    }

    func sendMessageWithAttachments(_: AttachmentMessageRequest) async throws -> DecryptedMessageWithReply {
        throw BloomAPIError.notConnected
    }

    func deleteMessage(messageID _: Int, forEveryone _: Bool) async throws -> MessageDeletedEvent {
        throw BloomAPIError.notConnected
    }

    func deleteChat(chatID _: Int, forEveryone _: Bool) async throws -> ChatDeletedEvent {
        throw BloomAPIError.notConnected
    }

    func getDraft(chatID _: Int) async throws -> Draft {
        throw BloomAPIError.notConnected
    }

    func saveDraft(chatID _: Int, content _: String) async throws -> Draft {
        throw BloomAPIError.notConnected
    }

    func deleteDraft(chatID _: Int) async throws {
        throw BloomAPIError.notConnected
    }

    func getUnsentMessages(chatID _: Int) async throws -> [UnsentMessage] {
        throw BloomAPIError.notConnected
    }

    func deleteUnsentMessage(id _: Int64) async throws {
        throw BloomAPIError.notConnected
    }

    func resendUnsentMessage(id _: Int64) async throws -> DecryptedMessageWithReply {
        throw BloomAPIError.notConnected
    }

    func resendUnsentMessages(chatID _: Int) async throws -> UnsentResendResult {
        throw BloomAPIError.notConnected
    }

    func uploadMedia(_: MediaUploadInput) async throws -> MediaAttachment {
        throw BloomAPIError.notConnected
    }

    func downloadMedia(
        _: MediaAttachment,
        destinationPath _: String
    ) async throws -> MediaDownloadResult {
        throw BloomAPIError.notConnected
    }

    func deleteMediaFile(uploadID _: Int64) async throws {
        throw BloomAPIError.notConnected
    }

    func deleteMediaAttachment(_: MediaAttachment) async throws {
        throw BloomAPIError.notConnected
    }

    func getMediaQuota() async throws -> MediaQuota {
        throw BloomAPIError.notConnected
    }

    func listMediaFiles(limit _: Int, beforeID _: Int64) async throws -> MediaFileList {
        throw BloomAPIError.notConnected
    }

    func uploadAvatar(data _: Data, contentType _: String) async throws -> User {
        throw BloomAPIError.notConnected
    }

    func userByUsername(_: String) async throws -> User {
        throw BloomAPIError.notConnected
    }
}
