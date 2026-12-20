@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent {
        let scope = forEveryone ? "everyone" : "me"
        let data = try await run { client in
            try client.deleteChat(nil, chatID: chatID, scope: scope)
        }
        return try await BloomRootJSON.decode(ChatDeletedEvent.self, from: data)
    }

    func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent {
        let scope = forEveryone ? "everyone" : "me"
        let data = try await run { client in
            try client.deleteMessage(nil, messageID: messageID, scope: scope)
        }
        return try await BloomRootJSON.decode(MessageDeletedEvent.self, from: data)
    }

    func registerMessagesDeletedListener(_ listener: ClientMessagesDeletedListenerProtocol?) {
        client.register(listener)
    }

    func unregisterMessagesDeletedListener() {
        client.unregisterMessagesDeletedListener()
    }
}
