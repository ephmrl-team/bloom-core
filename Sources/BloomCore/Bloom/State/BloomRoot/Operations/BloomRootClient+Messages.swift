@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func loadMessages(
        chatID: Int,
        beforeID: Int = 0,
        sourceType: String = "auto"
    ) async throws -> [DecryptedMessageWithReply] {
        try await run { client, token in
            let data = try client.loadMessagesProto(
                token,
                sourceType: sourceType,
                chatID: chatID,
                beforeID: beforeID
            )
            return try BloomRootProtoDecoder.decodeMessageList(data)
        }
    }

    func syncMessages(chatID: Int, afterID: Int = 0) async throws -> [DecryptedMessageWithReply] {
        try await run { client, token in
            let data = try client.syncMessagesProto(token, chatID: chatID, afterID: afterID)
            return try BloomRootProtoDecoder.decodeMessageList(data)
        }
    }

    func syncMessageDeletions(chatID: Int) async throws {
        try await run { client, token in
            try client.syncMessageDeletions(token, chatID: chatID)
        }
    }

    func loadThreadMessages(
        chatID: Int,
        messageID: Int,
        beforeID: Int = 0,
        afterID: Int = 0,
        count: Int = 100
    ) async throws -> [DecryptedMessageWithReply] {
        try await run { client, token in
            let data = try client.loadThreadMessages(
                token,
                chatID: chatID,
                messageID: messageID,
                beforeID: beforeID,
                afterID: afterID,
                count: count
            )
            return try BloomRootProtoDecoder.decodeMessageList(data)
        }
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        try await run { client, token in
            let messageIDsProto = BloomRootProtoEncoder.messageIDs(messageIDs)
            _ = try client.markMessagesSeenProto(
                token,
                chatID: chatID,
                messageIDsProto: messageIDsProto
            )
        }
    }

    func sendMessage(
        chatID: Int,
        replyToID: Int = -1,
        content: String,
        clientMessageID: String
    ) async throws -> DecryptedMessageWithReply {
        try await run { client, token in
            let data = try client.sendMessageProto(
                token,
                chatID: chatID,
                replyToID: replyToID,
                content: content,
                clientMessageID: clientMessageID
            )
            return try BloomRootProtoDecoder.decodeMessageWithReply(data)
        }
    }

    func registerMessagesListener(_ listener: (any MobileMessagesListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterMessagesListener() {
        client.unregisterMessagesListener()
    }

    func registerMessagesSeenListener(_ listener: (any MobileMessagesSeenListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterMessagesSeenListener() {
        client.unregisterMessagesSeenListener()
    }
}
