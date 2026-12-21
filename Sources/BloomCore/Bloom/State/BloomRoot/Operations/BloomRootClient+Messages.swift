@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func loadMessages(
        chatID: Int,
        beforeID: Int = 0,
        sourceType: String = "auto"
    ) async throws -> [DecryptedMessageWithReply] {
        let data = try await run { client, token in
            try client.loadMessagesJSON(token, sourceType: sourceType, chatID: chatID, beforeID: beforeID)
        }
        return try await BloomRootJSON.decode([DecryptedMessageWithReply].self, from: data)
    }

    func syncMessages(chatID: Int, afterID: Int = 0) async throws -> [DecryptedMessageWithReply] {
        let data = try await run { client, token in
            try client.syncMessagesJSON(token, chatID: chatID, afterID: afterID)
        }
        return try await BloomRootJSON.decode([DecryptedMessageWithReply].self, from: data)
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
        let data = try await run { client, token in
            try client.loadThreadMessages(
                token,
                chatID: chatID,
                messageID: messageID,
                beforeID: beforeID,
                afterID: afterID,
                count: count
            )
        }
        return try await BloomRootJSON.decode([DecryptedMessageWithReply].self, from: data)
    }

    func markMessagesSeen(chatID: Int, messageIDs: [Int]) async throws {
        let messageIDsJSON = try String(
            data: JSONEncoder().encode(messageIDs),
            encoding: .utf8
        ) ?? "[]"
        _ = try await run { client, token in
            try client.markMessagesSeenJSON(
                token,
                chatID: chatID,
                messageIDsJSON: messageIDsJSON
            )
        }
    }

    func sendMessage(
        chatID: Int,
        replyToID: Int = -1,
        content: String,
        clientMessageID: String
    ) async throws -> DecryptedMessageWithReply {
        let data = try await run { client, token in
            try client.sendMessage(
                withClientID: token,
                chatID: chatID,
                replyToID: replyToID,
                content: content,
                clientMessageID: clientMessageID
            )
        }
        return try await BloomRootJSON.decode(DecryptedMessageWithReply.self, from: data)
    }

    func registerMessagesListener(_ listener: ClientMessagesListenerProtocol?) {
        client.register(listener)
    }

    func unregisterMessagesListener() {
        client.unregisterMessagesListener()
    }

    func registerMessagesSeenListener(_ listener: ClientMessagesSeenListenerProtocol?) {
        client.register(listener)
    }

    func unregisterMessagesSeenListener() {
        client.unregisterMessagesSeenListener()
    }
}
