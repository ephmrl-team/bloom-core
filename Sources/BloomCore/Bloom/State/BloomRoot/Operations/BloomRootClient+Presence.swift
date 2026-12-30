@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func openChat(chatID: Int) async throws {
        try await run { client, _ in
            try client.openChat(chatID)
        }
    }

    func closeChat(chatID: Int) async throws {
        try await run { client, _ in
            try client.closeChat(chatID)
        }
    }

    func startTyping(chatID: Int) async throws {
        try await run { client, _ in
            try client.startTyping(chatID)
        }
    }

    func stopTyping(chatID: Int) async throws {
        try await run { client, _ in
            try client.stopTyping(chatID)
        }
    }

    func startRecording(chatID: Int) async throws {
        try await run { client, _ in
            try client.startRecording(chatID)
        }
    }

    func stopRecording(chatID: Int) async throws {
        try await run { client, _ in
            try client.stopRecording(chatID)
        }
    }

    func registerRecordingListener(_ listener: (any MobileRecordingListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterRecordingListener() {
        client.unregisterRecordingListener()
    }

    func registerTypingListener(_ listener: (any MobileTypingListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterTypingListener() {
        client.unregisterTypingListener()
    }
}
