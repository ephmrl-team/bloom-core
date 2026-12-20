@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getDraft(chatID: Int) async throws -> Draft {
        let data = try await run { client, _ in
            try client.getDraft(chatID)
        }
        return try await BloomRootJSON.decode(Draft.self, from: data)
    }

    func saveDraft(chatID: Int, content: String) async throws -> Draft {
        let data = try await run { client, _ in
            try client.saveDraft(chatID, content: content)
        }
        return try await BloomRootJSON.decode(Draft.self, from: data)
    }

    func deleteDraft(chatID: Int) async throws {
        _ = try await run { client, _ in
            try client.deleteDraft(chatID)
        }
    }
}
