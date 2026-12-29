@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage] {
        try await run { client, _ in
            let data = try client.getUnsentMessages(chatID)
            return try BloomRootProtoDecoder.decodeUnsentMessages(data)
        }
    }

    func deleteUnsentMessage(id: Int64) async throws {
        _ = try await run { client, _ in
            try client.deleteUnsentMessage(id)
        }
    }

    func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply {
        try await run { client, token in
            let data = try client.resendUnsentMessage(token, id_: id)
            return try BloomRootProtoDecoder.decodeMessageWithReply(data)
        }
    }

    func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult {
        try await run { client, token in
            let data = try client.resendUnsentMessages(token, chatID: chatID)
            return try BloomRootProtoDecoder.decodeUnsentResendResult(data)
        }
    }
}
