@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getDraft(chatID: Int) async throws -> Draft {
        try await run { client, _ in
            let data = try client.getDraft(chatID)
            return try BloomRootProtoDecoder.decodeDraft(data)
        }
    }

    func saveDraft(chatID: Int, content: String) async throws -> Draft {
        try await run { client, _ in
            let data = try client.saveDraft(chatID, content: content)
            return try BloomRootProtoDecoder.decodeDraft(data)
        }
    }

    func deleteDraft(chatID: Int) async throws {
        _ = try await run { client, _ in
            try client.deleteDraft(chatID)
        }
    }
}
