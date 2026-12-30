import Foundation

nonisolated enum BloomRootProtoEncoder {
    static func user(_ user: User) -> Data {
        var writer = BloomRootProtoWriter()
        writer.writeString(1, user.id)
        writer.writeString(2, user.username)
        writer.writeOptionalString(3, user.displayName)
        writer.writeOptionalString(4, user.description)
        writer.writeOptionalString(5, user.avatar)
        writer.writeOptionalString(6, user.avatarThumbhash)
        writer.writeString(7, user.mlKem768PublicKey)
        writer.writeString(8, user.x448PublicKey)
        writer.writeString(9, user.ed448PublicKey)
        writer.writeTimestamp(10, user.date)
        writer.writeBool(11, user.isBlocked)
        return writer.finish()
    }

    static func mediaUploadInput(_ input: MediaUploadInput) -> Data {
        var writer = BloomRootProtoWriter()
        writer.writeString(1, input.path)
        writer.writeString(2, input.name ?? "")
        writer.writeString(3, input.mimeType ?? "")
        writer.writeString(4, input.kind ?? "")
        writer.writeInt64(5, Int64(input.width ?? 0))
        writer.writeInt64(6, Int64(input.height ?? 0))
        writer.writeInt64(7, input.durationMs ?? 0)
        writer.writeString(8, input.thumbhash ?? "")
        writer.writeString(9, input.thumbnailData?.base64EncodedString() ?? "")
        writer.writeBytes(10, input.waveform ?? Data())
        return writer.finish()
    }

    static func mediaAttachment(_ attachment: MediaAttachment) -> Data {
        var writer = BloomRootProtoWriter()
        writer.writeString(1, attachment.id)
        writer.writeString(2, attachment.kind)
        writer.writeString(3, attachment.name)
        writer.writeString(4, attachment.mimeType)
        writer.writeInt64(5, attachment.size)
        writer.writeInt64(6, Int64(attachment.width ?? 0))
        writer.writeInt64(7, Int64(attachment.height ?? 0))
        writer.writeInt64(8, attachment.durationMs ?? 0)
        writer.writeString(9, attachment.thumbhash ?? "")
        writer.writeBytes(10, attachment.waveform ?? Data())
        writer.writeString(11, attachment.fileUrl)
        writer.writeInt64(12, attachment.encryptedSize)
        writer.writeInt64(13, Int64(attachment.chunkSize))
        return writer.finish()
    }

    static func mediaAttachmentList(_ attachments: [MediaAttachment]) -> Data {
        var writer = BloomRootProtoWriter()
        for attachment in attachments {
            writer.writeMessage(1, Array(mediaAttachment(attachment)))
        }
        return writer.finish()
    }

    static func messageIDs(_ ids: [Int]) -> Data {
        var writer = BloomRootProtoWriter()
        writer.writePackedInt64(1, ids.map(Int64.init))
        return writer.finish()
    }
}
