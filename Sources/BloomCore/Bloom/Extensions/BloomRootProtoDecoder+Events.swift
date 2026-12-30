import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeChatDeletedEvent(_ data: Data) throws -> ChatDeletedEvent {
        var reader = BloomRootProtoReader(data)
        var type = ""
        var chatID = 0
        var forEveryone = false
        var deletedAt: Date?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): type = try reader.readString()
            case (2, 0): chatID = Int(try reader.readInt64())
            case (3, 0): forEveryone = try reader.readBool()
            case (4, 2):
                var sub = try reader.readMessage()
                deletedAt = try timestamp(&sub)
            default: try reader.skipField(field)
            }
        }
        return ChatDeletedEvent(
            type: type.isEmpty ? "chat.deleted" : type,
            chatId: chatID,
            forEveryone: forEveryone,
            deletedAt: deletedAt
        )
    }

    static func decodeMessageDeletedEvent(_ data: Data) throws -> MessageDeletedEvent {
        var reader = BloomRootProtoReader(data)
        var type = ""
        var id = 0
        var chatID = 0
        var messageIDs: [Int] = []
        var forEveryone = false
        var deletedAt: Date?
        while let field = try reader.nextField() {
            switch field.number {
            case 1 where field.wireType == 2: type = try reader.readString()
            case 2 where field.wireType == 0: id = Int(try reader.readInt64())
            case 3 where field.wireType == 0: chatID = Int(try reader.readInt64())
            case 4: messageIDs.append(contentsOf: try reader.readInt64Values(field).map(Int.init))
            case 5 where field.wireType == 0: forEveryone = try reader.readBool()
            case 6 where field.wireType == 2:
                var sub = try reader.readMessage()
                deletedAt = try timestamp(&sub)
            default: try reader.skipField(field)
            }
        }
        return MessageDeletedEvent(
            type: type.isEmpty ? "message.deleted" : type,
            id: id,
            chatId: chatID,
            messageIds: messageIDs,
            forEveryone: forEveryone,
            deletedAt: deletedAt
        )
    }

    static func decodeMessageSeenEvent(_ data: Data) throws -> MessageSeenEvent {
        var reader = BloomRootProtoReader(data)
        var type = ""
        var userID = ""
        var chatID = 0
        var seenAt = Date.distantPast
        var lastReadMessageID = 0
        var messages: [Int] = []
        while let field = try reader.nextField() {
            switch field.number {
            case 1 where field.wireType == 2: type = try reader.readString()
            case 2 where field.wireType == 2: userID = try reader.readString()
            case 3 where field.wireType == 0: chatID = Int(try reader.readInt64())
            case 4 where field.wireType == 2:
                var sub = try reader.readMessage()
                seenAt = try timestamp(&sub)
            case 5 where field.wireType == 0: lastReadMessageID = Int(try reader.readInt64())
            case 6: messages.append(contentsOf: try reader.readInt64Values(field).map(Int.init))
            default: try reader.skipField(field)
            }
        }
        return MessageSeenEvent(
            type: type.isEmpty ? "message.seen" : type,
            userId: userID,
            chatId: chatID,
            seenAt: seenAt,
            lastReadMessageId: lastReadMessageID,
            messages: messages
        )
    }

    static func decodeTypingUpdateEvent(_ data: Data) throws -> TypingUpdateEvent {
        var reader = BloomRootProtoReader(data)
        var type = ""
        var chatID = 0
        var userID = ""
        var isTyping = false
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): type = try reader.readString()
            case (2, 0): chatID = Int(try reader.readInt64())
            case (3, 2): userID = try reader.readString()
            case (4, 0): isTyping = try reader.readBool()
            default: try reader.skipField(field)
            }
        }
        return TypingUpdateEvent(
            type: type.isEmpty ? "typing.update" : type,
            chatId: chatID,
            userId: userID,
            isTyping: isTyping
        )
    }

    static func decodeRecordingUpdateEvent(_ data: Data) throws -> RecordingUpdateEvent {
        var reader = BloomRootProtoReader(data)
        var type = ""
        var chatID = 0
        var userID = ""
        var isRecording = false
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): type = try reader.readString()
            case (2, 0): chatID = Int(try reader.readInt64())
            case (3, 2): userID = try reader.readString()
            case (4, 0): isRecording = try reader.readBool()
            default: try reader.skipField(field)
            }
        }
        return RecordingUpdateEvent(
            type: type.isEmpty ? "recording.update" : type,
            chatId: chatID,
            userId: userID,
            isRecording: isRecording
        )
    }

    static func decodeLinkPreviewState(_ data: Data) throws -> LinkPreviewState {
        var reader = BloomRootProtoReader(data)
        var chatID = 0
        var url: String?
        var status = LinkPreviewState.Status.idle
        var preview: LinkPreview?
        var error: String?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): chatID = Int(try reader.readInt64())
            case (2, 2):
                let value = try reader.readString()
                url = value.isEmpty ? nil : value
            case (3, 2):
                let raw = try reader.readString()
                if !raw.isEmpty {
                    status = LinkPreviewState.Status(rawValue: raw) ?? .failed
                }
            case (4, 2):
                var sub = try reader.readMessage()
                preview = try decodeLinkPreview(&sub)
            case (5, 2):
                let value = try reader.readString()
                error = value.isEmpty ? nil : value
            default: try reader.skipField(field)
            }
        }
        return LinkPreviewState(chatId: chatID, url: url, status: status, preview: preview, error: error)
    }
}
