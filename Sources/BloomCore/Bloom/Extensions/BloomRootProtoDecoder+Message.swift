import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeMessageList(_ data: Data) throws -> [DecryptedMessageWithReply] {
        var reader = BloomRootProtoReader(data)
        var messages: [DecryptedMessageWithReply] = []
        while let field = try reader.nextField() {
            guard field.number == 1, field.wireType == 2 else {
                try reader.skipField(field)
                continue
            }
            var sub = try reader.readMessage()
            messages.append(try decodeMessageWithReply(&sub))
        }
        return messages
    }

    static func decodeMessageWithReply(_ data: Data) throws -> DecryptedMessageWithReply {
        var reader = BloomRootProtoReader(data)
        return try decodeMessageWithReply(&reader)
    }

    static func decodeMessageWithReply(_ reader: inout BloomRootProtoReader) throws -> DecryptedMessageWithReply {
        var message: DecryptedMessage?
        var replyTo: DecryptedMessage?
        var seen: Date?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2):
                var sub = try reader.readMessage()
                message = try decodeMessage(&sub)
            case (2, 2):
                var sub = try reader.readMessage()
                replyTo = try decodeMessage(&sub)
            case (3, 2):
                var sub = try reader.readMessage()
                seen = try timestamp(&sub)
            default:
                try reader.skipField(field)
            }
        }
        guard let message else { throw BloomRootProtoError.malformed }
        return DecryptedMessageWithReply(message: message, replyTo: replyTo, seen: seen)
    }

    static func decodeMessage(_ reader: inout BloomRootProtoReader) throws -> DecryptedMessage {
        var id = 0
        var chatID: Int?
        var clientMessageID: String?
        var threadRootID: Int?
        var content = ""
        var attachments: [MediaAttachment] = []
        var preview: LinkPreview?
        var authorID = ""
        var timestampValue: Int64 = 0
        var createdAt = Date.distantPast
        var thread: MessageThreadInfo?

        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): id = Int(try reader.readInt64())
            case (2, 0):
                let value = Int(try reader.readInt64())
                chatID = value == 0 ? nil : value
            case (3, 2): content = try reader.readString()
            case (4, 2):
                var sub = try reader.readMessage()
                attachments.append(try decodeAttachment(&sub))
            case (5, 2):
                var sub = try reader.readMessage()
                preview = try decodeLinkPreview(&sub)
            case (6, 2): authorID = try reader.readString()
            case (7, 0): timestampValue = try reader.readInt64()
            case (8, 2):
                var sub = try reader.readMessage()
                createdAt = try timestamp(&sub)
            case (9, 0): threadRootID = Int(try reader.readInt64())
            case (10, 2):
                var sub = try reader.readMessage()
                thread = try decodeThreadInfo(&sub)
            case (11, 2):
                let value = try reader.readString()
                clientMessageID = value.isEmpty ? nil : value
            default:
                try reader.skipField(field)
            }
        }

        return DecryptedMessage(
            id: id,
            chatId: chatID,
            clientMessageId: clientMessageID,
            threadRootId: threadRootID,
            content: content,
            authorId: authorID,
            timestamp: timestampValue,
            createdAt: createdAt,
            thread: thread,
            attachments: attachments,
            preview: preview
        )
    }

    static func decodeThreadInfo(_ reader: inout BloomRootProtoReader) throws -> MessageThreadInfo {
        var rootID = 0
        var replyCount = 0
        var lastReplyID: Int?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): rootID = Int(try reader.readInt64())
            case (2, 0): replyCount = Int(try reader.readInt64())
            case (3, 0):
                let value = Int(try reader.readInt64())
                lastReplyID = value == 0 ? nil : value
            default: try reader.skipField(field)
            }
        }
        return MessageThreadInfo(rootId: rootID, replyCount: replyCount, lastReplyId: lastReplyID)
    }
}
