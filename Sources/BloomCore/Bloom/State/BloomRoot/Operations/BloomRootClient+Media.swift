@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment {
        try await run { client, token in
            let inputProto = BloomRootProtoEncoder.mediaUploadInput(input)
            let data = try client.uploadMediaProto(token, inputProto: inputProto)
            return try BloomRootProtoDecoder.decodeAttachment(data)
        }
    }

    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String = ""
    ) async throws -> MediaDownloadResult {
        try await run { client, token in
            let attachmentProto = BloomRootProtoEncoder.mediaAttachment(attachment)
            let data = try client.downloadMediaProto(
                token,
                attachmentProto: attachmentProto,
                destinationPath: destinationPath
            )
            return try BloomRootProtoDecoder.decodeDownloadResult(data)
        }
    }

    func deleteMediaFile(uploadID: Int64) async throws {
        _ = try await run { client, token in
            try client.deleteMediaFile(token, uploadID: uploadID)
        }
    }

    func deleteMediaAttachment(_ attachment: MediaAttachment) async throws {
        try await run { client, token in
            let attachmentProto = BloomRootProtoEncoder.mediaAttachment(attachment)
            _ = try client.deleteMediaAttachmentProto(token, attachmentProto: attachmentProto)
        }
    }

    func getMediaQuota() async throws -> MediaQuota {
        try await run { client, token in
            let data = try client.getMediaQuota(token)
            return try BloomRootProtoDecoder.decodeQuota(data)
        }
    }

    func listMediaFiles(limit: Int = 50, beforeID: Int64 = 0) async throws -> MediaFileList {
        try await run { client, token in
            let data = try client.listMediaFiles(token, limit: limit, beforeID: beforeID)
            return try BloomRootProtoDecoder.decodeMediaFileList(data)
        }
    }

    func registerProgressListener(_ listener: (any MobileMediaProgressListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterProgressListener() {
        client.unregisterProgressListener()
    }

    func sendMessageWithAttachments(
        _ request: AttachmentMessageRequest
    ) async throws -> DecryptedMessageWithReply {
        try await run { client, token in
            let attachmentsProto = BloomRootProtoEncoder.mediaAttachmentList(request.attachments)
            let data = try client.sendMessage(
                withAttachmentsProto: token,
                chatID: request.chatID,
                replyToID: request.replyToID,
                caption: request.content,
                attachmentsProto: attachmentsProto,
                clientMessageID: request.clientMessageID
            )
            return try BloomRootProtoDecoder.decodeMessageWithReply(data)
        }
    }
}
