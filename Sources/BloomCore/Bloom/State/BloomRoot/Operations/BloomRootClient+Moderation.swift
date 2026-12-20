//
//  BloomRootClient+Moderation.swift
//  Bloom
//

@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func blockUser(userID: String) async throws {
        _ = try await run { client, token in
            try client.blockUser(token, userID: userID)
        }
    }

    func unblockUser(userID: String) async throws {
        _ = try await run { client, token in
            try client.unblockUser(token, userID: userID)
        }
    }

    func isUserBlocked(userID: String) async throws -> Bool {
        let data = try await run { client, token in
            try client.isUserBlocked(token, userID: userID)
        }
        return try await BloomRootJSON.decode(UserBlockState.self, from: data).isBlocked
    }

    func reportUser(userID: String, reason: String) async throws {
        _ = try await run { client, token in
            try client.reportUserReason(token, userID: userID, reason: reason)
        }
    }

    func deleteAccount() async throws {
        _ = try await run { client, token in
            try client.deleteAccount(token)
        }
    }
}
