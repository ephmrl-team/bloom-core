@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment {
        let json = try jsonString(input)
        let data = try await run { client, token in
            try client.uploadMediaJSON(token, inputJSON: json)
        }
        return try await BloomRootJSON.decode(MediaAttachment.self, from: data)
    }

    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String = ""
    ) async throws -> MediaDownloadResult {
        let json = try jsonString(attachment)
        let data = try await run { client, token in
            try client.downloadMediaJSON(token, attachmentJSON: json, destinationPath: destinationPath)
        }
        return try await BloomRootJSON.decode(MediaDownloadResult.self, from: data)
    }

    func deleteMediaFile(uploadID: Int64) async throws {
        _ = try await run { client, token in
            try client.deleteMediaFile(token, uploadID: uploadID)
        }
    }

    func deleteMediaAttachment(_ attachment: MediaAttachment) async throws {
        let json = try jsonString(attachment)
        _ = try await run { client, token in
            try client.deleteMediaAttachmentJSON(token, attachmentJSON: json)
        }
    }

    func getMediaQuota() async throws -> MediaQuota {
        let data = try await run { client, token in
            try client.getMediaQuota(token)
        }
        return try await BloomRootJSON.decode(MediaQuota.self, from: data)
    }

    func listMediaFiles(limit: Int = 50, beforeID: Int64 = 0) async throws -> MediaFileList {
        let data = try await run { client, token in
            try client.listMediaFiles(token, limit: limit, beforeID: beforeID)
        }
        return try await BloomRootJSON.decode(MediaFileList.self, from: data)
    }

    func sendMessageWithAttachments(
        _ request: AttachmentMessageRequest
    ) async throws -> DecryptedMessageWithReply {
        let json = try jsonString(request.attachments)
        let data = try await run { client, token in
            try client.sendMessage(
                withAttachmentsJSON: token,
                chatID: request.chatID,
                replyToID: request.replyToID,
                caption: request.content,
                attachmentsJSON: json,
                clientMessageID: request.clientMessageID
            )
        }
        return try await BloomRootJSON.decode(DecryptedMessageWithReply.self, from: data)
    }

    private func jsonString<T: Encodable>(_ value: T) throws -> String {
        let data = try BloomRootJSON.makeEncoder().encode(value)
        guard let string = String(bytes: data, encoding: .utf8) else {
            throw BloomRootError.missingPayload
        }
        return string
    }
}
