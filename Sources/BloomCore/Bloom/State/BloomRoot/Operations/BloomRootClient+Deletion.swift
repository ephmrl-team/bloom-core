@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent {
        let scope = forEveryone ? "everyone" : "me"
        return try await run { client, token in
            let data = try client.deleteChat(token, chatID: chatID, scope: scope)
            return try BloomRootProtoDecoder.decodeChatDeletedEvent(data)
        }
    }

    func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent {
        let scope = forEveryone ? "everyone" : "me"
        return try await run { client, token in
            let data = try client.deleteMessage(token, messageID: messageID, scope: scope)
            return try BloomRootProtoDecoder.decodeMessageDeletedEvent(data)
        }
    }

    func registerMessagesDeletedListener(_ listener: (any MobileMessagesDeletedListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterMessagesDeletedListener() {
        client.unregisterMessagesDeletedListener()
    }
}
