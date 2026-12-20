@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage] {
        let data = try await run { client, _ in
            try client.getUnsentMessages(chatID)
        }
        return try await BloomRootJSON.decode([UnsentMessage].self, from: data)
    }

    func deleteUnsentMessage(id: Int64) async throws {
        _ = try await run { client, _ in
            try client.deleteUnsentMessage(id)
        }
    }

    func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply {
        let data = try await run { client, token in
            try client.resendUnsentMessage(token, id_: id)
        }
        return try await BloomRootJSON.decode(DecryptedMessageWithReply.self, from: data)
    }

    func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult {
        let data = try await run { client, token in
            try client.resendUnsentMessages(token, chatID: chatID)
        }
        return try await BloomRootJSON.decode(UnsentResendResult.self, from: data)
    }
}
