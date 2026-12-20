import Foundation

extension BloomRootAPI {
    func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent {
        try await client.deleteMessage(messageID: messageID, forEveryone: forEveryone)
    }

    func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent {
        try await client.deleteChat(chatID: chatID, forEveryone: forEveryone)
    }

    func getDraft(chatID: Int) async throws -> Draft {
        try await client.getDraft(chatID: chatID)
    }

    func saveDraft(chatID: Int, content: String) async throws -> Draft {
        try await client.saveDraft(chatID: chatID, content: content)
    }

    func deleteDraft(chatID: Int) async throws {
        try await client.deleteDraft(chatID: chatID)
    }

    func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage] {
        try await client.getUnsentMessages(chatID: chatID)
    }

    func deleteUnsentMessage(id: Int64) async throws {
        try await client.deleteUnsentMessage(id: id)
    }

    func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply {
        try await client.resendUnsentMessage(id: id)
    }

    func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult {
        try await client.resendUnsentMessages(chatID: chatID)
    }

    func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment {
        try await client.uploadMedia(input)
    }

    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String
    ) async throws -> MediaDownloadResult {
        try await client.downloadMedia(attachment, destinationPath: destinationPath)
    }

    func deleteMediaFile(uploadID: Int64) async throws {
        try await client.deleteMediaFile(uploadID: uploadID)
    }

    func deleteMediaAttachment(_ attachment: MediaAttachment) async throws {
        try await client.deleteMediaAttachment(attachment)
    }

    func getMediaQuota() async throws -> MediaQuota {
        try await client.getMediaQuota()
    }

    func listMediaFiles(limit: Int, beforeID: Int64) async throws -> MediaFileList {
        try await client.listMediaFiles(limit: limit, beforeID: beforeID)
    }
}
