@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func createChat(_ request: CreateChatRequest) async throws -> ChatResponse {
        let data = try await run { client, token in
            let sdkRequest = ClientCreateChatRequest()
            sdkRequest.userID = request.userId
            return try client.createChat(token, receiverUser: sdkRequest)
        }
        return try await BloomRootJSON.decode(ChatResponse.self, from: data)
    }

    func getChatsData() async throws -> Data {
        try await run { client, token in
            try client.getChats(token)
        }
    }

    func getChats() async throws -> [ChatResponse] {
        let data = try await getChatsData()
        return try await BloomRootJSON.decode([ChatResponse].self, from: data)
    }

    func getLocalChats() async throws -> [ChatResponse] {
        let data = try await run { client, _ in
            try client.getLocalChats()
        }
        return try await BloomRootJSON.decode([ChatResponse].self, from: data)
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

    func registerChatsListener(_ listener: ClientChatsListenerProtocol?) {
        client.register(listener)
    }

    func unregisterChatsListener() {
        client.unregisterChatsListener()
    }
}
