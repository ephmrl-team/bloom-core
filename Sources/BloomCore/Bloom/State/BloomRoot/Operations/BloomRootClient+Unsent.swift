@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage] {
        let data = try await run { client in
            try client.getUnsentMessages(chatID)
        }
        return try await BloomRootJSON.decode([UnsentMessage].self, from: data)
    }

    func deleteUnsentMessage(id: Int64) async throws {
        _ = try await run { client in
            try client.deleteUnsentMessage(id)
        }
    }

    func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply {
        let data = try await run { client in
            try client.resendUnsentMessage(nil, id_: id)
        }
        return try await BloomRootJSON.decode(DecryptedMessageWithReply.self, from: data)
    }

    func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult {
        let data = try await run { client in
            try client.resendUnsentMessages(nil, chatID: chatID)
        }
        return try await BloomRootJSON.decode(UnsentResendResult.self, from: data)
    }
}
