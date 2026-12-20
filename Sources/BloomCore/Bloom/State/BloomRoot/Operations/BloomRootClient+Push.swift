@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func registerPushToken(token: String, environment: String) async throws {
        _ = try await run { client, cancelToken in
            try client.registerPush(
                cancelToken,
                tokenValue: token,
                environment: environment
            )
        }
    }

    func unregisterPushToken(token: String) async throws {
        _ = try await run { client, cancelToken in
            try client.unregisterPush(
                cancelToken,
                tokenValue: token
            )
        }
    }
}
