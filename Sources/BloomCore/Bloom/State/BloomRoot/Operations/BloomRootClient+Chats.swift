@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func createChat(_ request: CreateChatRequest) async throws -> ChatResponse {
        try await run { client, token in
            let data = try client.createChat(token, userID: request.userId)
            return try BloomRootProtoDecoder.decodeChat(data)
        }
    }

    func getChatsData() async throws -> Data {
        try await run { client, token in
            let data = try client.getChats(token)
            let chats = try BloomRootProtoDecoder.decodeChatList(data)
            return try BloomRootJSON.makeEncoder().encode(chats)
        }
    }

    func getChats() async throws -> [ChatResponse] {
        try await run { client, token in
            let data = try client.getChats(token)
            return try BloomRootProtoDecoder.decodeChatList(data)
        }
    }

    func getLocalChats() async throws -> [ChatResponse] {
        try await run { client, _ in
            let data = try client.getLocalChats()
            return try BloomRootProtoDecoder.decodeChatList(data)
        }
    }

    func setChatMuted(chatID: Int, isMuted: Bool) async throws {
        _ = try await run { client, token in
            if isMuted {
                return try client.muteChat(token, chatID: chatID)
            }
            return try client.unmuteChat(token, chatID: chatID)
        }
    }

    func setChatPinned(chatID: Int, isPinned: Bool) async throws {
        _ = try await run { client, token in
            if isPinned {
                return try client.pinChat(token, chatID: chatID)
            }
            return try client.unpinChat(token, chatID: chatID)
        }
    }

    func startChatsSync() {
        client.startChatsSync()
    }

    func stopChatsSync() {
        client.stopChatsSync()
    }

    func registerChatsListener(_ listener: (any MobileChatsListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterChatsListener() {
        client.unregisterChatsListener()
    }
}
