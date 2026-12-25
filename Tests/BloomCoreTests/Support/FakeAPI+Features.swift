//
//  FakeAPI+Features.swift
//  Bloom
//

@testable import BloomCore
import Foundation

@MainActor
extension FakeAPI {
    func user(id: String) async throws -> User {
        guard let userResult else { throw StubError() }
        return try userResult.get()
    }

    func freshUser(id: String) async throws -> User {
        try await user(id: id)
    }

    func editUser(_ request: EditRequest) async throws -> User {
        guard let editUserResult else { throw StubError() }
        return try editUserResult.get()
    }

    func setChatMuted(chatID: Int, isMuted: Bool) async throws {}

    func setChatPinned(chatID: Int, isPinned: Bool) async throws {
        pinRequests.append((chatID, isPinned))
        if let pinError {
            throw pinError
        }
    }

    func blockUser(id _: String) async throws {}

    func unblockUser(id _: String) async throws {}

    func isUserBlocked(id _: String) async throws -> Bool {
        false
    }

    func reportUser(id _: String, reason _: String) async throws {}

    func recoveryPhrase() -> String? {
        nil
    }

    func registerPushToken(token _: String, environment _: String) async throws {}

    func unregisterPushToken(token _: String) async throws {}

    func freeMemory() {}

    func sendMessageWithAttachments(
        _ request: AttachmentMessageRequest
    ) async throws -> DecryptedMessageWithReply {
        sentAttachmentMessages.append(
            SentAttachmentMessage(
                chatID: request.chatID,
                content: request.content,
                attachments: request.attachments,
                clientMessageID: request.clientMessageID,
                replyToID: request.replyToID
            )
        )
        if let sendHandler {
            return try sendHandler(request.content, request.clientMessageID, request.replyToID)
        }
        guard let sendResult else { throw StubError() }
        return try sendResult.get()
    }

    func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent {
        MessageDeletedEvent(
            chatId: messageChatIDs[messageID] ?? 0,
            messageIds: [messageID],
            forEveryone: forEveryone
        )
    }

    func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent {
        ChatDeletedEvent(chatId: chatID, forEveryone: forEveryone)
    }

    func updateLinkPreview(chatID: Int, text: String) async throws -> LinkPreviewState {
        linkPreviewUpdates.append((chatID, text))
        if let linkPreviewResult {
            return try linkPreviewResult.get()
        }
        return LinkPreviewState(chatId: chatID, status: .idle)
    }

    func getLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        linkPreviewGets.append(chatID)
        return LinkPreviewState(chatId: chatID, status: .idle)
    }

    func cancelLinkPreview(chatID: Int) async throws -> LinkPreviewState {
        linkPreviewCancels.append(chatID)
        return LinkPreviewState(chatId: chatID, status: .idle)
    }

    func getDraft(chatID: Int) async throws -> Draft {
        Draft(chatId: chatID)
    }

    func saveDraft(chatID: Int, content: String) async throws -> Draft {
        Draft(chatId: chatID, content: content)
    }

    func deleteDraft(chatID _: Int) async throws {}

    func getUnsentMessages(chatID _: Int) async throws -> [UnsentMessage] {
        unsentMessages
    }

    func deleteUnsentMessage(id _: Int64) async throws {}

    func resendUnsentMessage(id _: Int64) async throws -> DecryptedMessageWithReply {
        guard let sendResult else { throw StubError() }
        return try sendResult.get()
    }

    func resendUnsentMessages(chatID _: Int) async throws -> UnsentResendResult {
        UnsentResendResult()
    }

    func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment {
        MediaAttachment(
            id: "media-1",
            kind: input.kind ?? "file",
            name: input.name ?? "",
            mimeType: input.mimeType ?? "application/octet-stream",
            size: 0,
            width: input.width,
            height: input.height,
            durationMs: input.durationMs,
            thumbhash: input.thumbhash,
            waveform: input.waveform,
            fileUrl: "file:///tmp/mock",
            encryptedSize: 0,
            chunkSize: 1 << 20
        )
    }

    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String
    ) async throws -> MediaDownloadResult {
        MediaDownloadResult(path: destinationPath, size: attachment.size, cached: false)
    }

    func deleteMediaFile(uploadID _: Int64) async throws {}

    func deleteMediaAttachment(_: MediaAttachment) async throws {}

    func getMediaQuota() async throws -> MediaQuota {
        MediaQuota(
            total: MediaQuota.Period(limit: 0, used: 0, reserved: 0, remaining: 0),
            pending: 0,
            maxFileSize: 0,
            maxBlobSize: 0,
            maxPending: 0
        )
    }

    func listMediaFiles(limit _: Int, beforeID _: Int64) async throws -> MediaFileList {
        MediaFileList()
    }

    func uploadAvatar(data _: Data, contentType _: String) async throws -> User {
        guard let userResult else { throw StubError() }
        return try userResult.get()
    }

    func deleteAvatar() async throws -> User {
        guard let userResult else { throw StubError() }
        var user = try userResult.get()
        user.avatar = nil
        user.avatarThumbhash = nil
        return user
    }

    func userByUsername(_: String) async throws -> User {
        guard let userResult else { throw StubError() }
        return try userResult.get()
    }
}
