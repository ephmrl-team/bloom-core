import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeChatList(_ data: Data) throws -> [ChatResponse] {
        var reader = BloomRootProtoReader(data)
        var chats: [ChatResponse] = []
        while let field = try reader.nextField() {
            guard field.number == 1, field.wireType == 2 else {
                try reader.skipField(field)
                continue
            }
            var sub = try reader.readMessage()
            chats.append(try decodeChat(&sub))
        }
        return chats
    }

    static func decodeChat(_ data: Data) throws -> ChatResponse {
        var reader = BloomRootProtoReader(data)
        return try decodeChat(&reader)
    }

    static func decodeChat(_ reader: inout BloomRootProtoReader) throws -> ChatResponse {
        var id = 0
        var members: [User]?
        var handshake: Handshake?
        var title: String?
        var type = ""
        var createdAt = Date.distantPast
        var online = false
        var lastSeenAt: Date?
        var isMuted = false
        var isPinned = false
        var pinnedAt: Date?
        var me: User?
        var recipient: User?
        var lastMessage: DecryptedMessageWithReply?
        var lastReadMessage: DecryptedMessageWithReply?
        var lastReadMessageID: Int?
        var unreadCount = 0
        var chatFingerprint: String?

        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): id = Int(try reader.readInt64())
            case (2, 2):
                var sub = try reader.readMessage()
                var list = members ?? []
                list.append(try decodeUser(&sub))
                members = list
            case (3, 2):
                var sub = try reader.readMessage()
                handshake = try decodeHandshake(&sub)
            case (4, 2):
                let value = try reader.readString()
                title = value.isEmpty ? nil : value
            case (5, 2): type = try reader.readString()
            case (6, 2):
                var sub = try reader.readMessage()
                createdAt = try timestamp(&sub)
            case (7, 0): online = try reader.readBool()
            case (8, 2):
                var sub = try reader.readMessage()
                lastSeenAt = try timestamp(&sub)
            case (9, 0): isMuted = try reader.readBool()
            case (10, 0): isPinned = try reader.readBool()
            case (11, 2):
                var sub = try reader.readMessage()
                pinnedAt = try timestamp(&sub)
            case (12, 2):
                var sub = try reader.readMessage()
                me = try decodeUser(&sub)
            case (13, 2):
                var sub = try reader.readMessage()
                recipient = try decodeUser(&sub)
            case (14, 2):
                var sub = try reader.readMessage()
                lastMessage = try decodeMessageWithReply(&sub)
            case (15, 2):
                var sub = try reader.readMessage()
                lastReadMessage = try decodeMessageWithReply(&sub)
            case (16, 0):
                let value = Int(try reader.readInt64())
                lastReadMessageID = value == 0 ? nil : value
            case (17, 0): unreadCount = Int(try reader.readInt64())
            case (18, 2):
                let value = try reader.readString()
                chatFingerprint = value.isEmpty ? nil : value
            default: try reader.skipField(field)
            }
        }

        let rawChat = RawChat(
            id: id,
            members: members,
            handshake: handshake,
            title: title,
            type: type,
            createdAt: createdAt,
            online: online,
            lastSeenAt: lastSeenAt,
            isMuted: isMuted,
            isPinned: isPinned,
            pinnedAt: pinnedAt
        )
        return ChatResponse(
            rawChat: rawChat,
            me: me,
            recipient: recipient,
            lastMessage: lastMessage,
            lastReadMessage: lastReadMessage,
            lastReadMessageId: lastReadMessageID,
            unreadCount: unreadCount,
            chatFingerprint: chatFingerprint
        )
    }

    static func decodeHandshake(_ reader: inout BloomRootProtoReader) throws -> Handshake {
        var version = ""
        var receiverCiphertext = ""
        var senderEphemeralX448 = ""
        var senderSignature = ""
        var encryptedSyncKey = EncryptedSyncKey(ciphertext: "", nonce: "")
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): version = try reader.readString()
            case (2, 2): receiverCiphertext = try reader.readString()
            case (3, 2): senderEphemeralX448 = try reader.readString()
            case (4, 2): senderSignature = try reader.readString()
            case (5, 2):
                var sub = try reader.readMessage()
                encryptedSyncKey = try decodeEncryptedSyncKey(&sub)
            default: try reader.skipField(field)
            }
        }
        return Handshake(
            version: version,
            receiverCiphertext: receiverCiphertext,
            senderEphemeralX448: senderEphemeralX448,
            senderSignature: senderSignature,
            encryptedSyncKey: encryptedSyncKey
        )
    }

    static func decodeEncryptedSyncKey(_ reader: inout BloomRootProtoReader) throws -> EncryptedSyncKey {
        var ciphertext = ""
        var nonce = ""
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): ciphertext = try reader.readString()
            case (2, 2): nonce = try reader.readString()
            default: try reader.skipField(field)
            }
        }
        return EncryptedSyncKey(ciphertext: ciphertext, nonce: nonce)
    }

    static func decodeDraft(_ data: Data) throws -> Draft {
        var reader = BloomRootProtoReader(data)
        var chatID = 0
        var content = ""
        var updatedAt: Date?
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): chatID = Int(try reader.readInt64())
            case (2, 2): content = try reader.readString()
            case (3, 2):
                var sub = try reader.readMessage()
                updatedAt = try timestamp(&sub)
            default: try reader.skipField(field)
            }
        }
        return Draft(chatId: chatID, content: content, updatedAt: updatedAt)
    }
}
