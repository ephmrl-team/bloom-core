//
//  FakeAPI+Features.swift
//  Bloom
//

@testable import BloomCore
import Foundation

@MainActor
extension FakeAPI {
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

    func getDraft(chatID: Int) async throws -> Draft {
        Draft(chatId: chatID)
    }

    func saveDraft(chatID: Int, content: String) async throws -> Draft {
        Draft(chatId: chatID, content: content)
    }

    func deleteDraft(chatID _: Int) async throws {}

    func getUnsentMessages(chatID _: Int) async throws -> [UnsentMessage] {
        []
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

    func userByUsername(_: String) async throws -> User {
        guard let userResult else { throw StubError() }
        return try userResult.get()
    }
}
