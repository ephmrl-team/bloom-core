@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func register() async throws -> RegisterResult {
        try await run { client, token in
            let result = try client.register(token)
            let user = try BloomRootProtoDecoder.decodeUser(result.userProto ?? Data())
            let userJSON = try BloomRootJSON.makeEncoder().encode(user)
            return RegisterResult(
                userJSON: userJSON,
                rawRecoveryKey: result.rawRecoveryKey
            )
        }
    }

    func login(rawRecoveryKey: String) async throws -> LoginResult {
        try await run { client, token in
            let result = try client.login(token, rawRecoveryKey: rawRecoveryKey)
            let user = try BloomRootProtoDecoder.decodeUser(result.userProto ?? Data())
            let userJSON = try BloomRootJSON.makeEncoder().encode(user)
            return LoginResult(userJSON: userJSON)
        }
    }

    func rotateRecoveryKey() async throws -> String {
        try await run { client, token in
            let data = try client.rotateRecoveryKey(token)
            return try BloomRootProtoDecoder.decodeRotateRecoveryKey(data)
        }
    }

    func restoreSession() async throws -> LoginResult {
        try await run { client, _ in
            let result = try client.restoreSession()
            let user = try BloomRootProtoDecoder.decodeUser(result.userProto ?? Data())
            let userJSON = try BloomRootJSON.makeEncoder().encode(user)
            return LoginResult(userJSON: userJSON)
        }
    }

    func updateCredentials(userJSON: Data) async throws {
        try await run { client, _ in
            try client.updateCredentialsUserJSON(userJSON)
        }
    }

    func setToken(_ token: String?) {
        client.setToken(token)
    }

    func clearCredentials() {
        client.clearCredentials()
    }
}
