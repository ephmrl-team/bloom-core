@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func register() async throws -> RegisterResult {
        try await run { client, token in
            let result = try client.register(token)
            let user = try BloomRootProtoDecoder.decodeUser(result.userProto ?? Data())
            return RegisterResult(user: user, rawRecoveryKey: result.rawRecoveryKey)
        }
    }

    func login(rawRecoveryKey: String) async throws -> LoginResult {
        try await run { client, token in
            let result = try client.login(token, rawRecoveryKey: rawRecoveryKey)
            let user = try BloomRootProtoDecoder.decodeUser(result.userProto ?? Data())
            return LoginResult(user: user)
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
            return LoginResult(user: user)
        }
    }

    func updateCredentials(user: User) async throws {
        try await run { client, _ in
            let userProto = BloomRootProtoEncoder.user(user)
            try client.updateCredentialsUser(userProto)
        }
    }

    func setToken(_ token: String?) {
        client.setToken(token)
    }

    func clearCredentials() {
        client.clearCredentials()
    }
}
