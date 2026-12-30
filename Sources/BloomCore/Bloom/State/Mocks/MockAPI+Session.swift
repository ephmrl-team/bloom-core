//
//  MockAPI+Session.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    public extension MockAPI {
        func restoreSession() async throws -> User? {
            nil
        }

        func register() async throws -> (recoveryPhrase: String?, user: User) {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            setRecoveryPhrase(MockData.mnemonic)
            return (phrase, MockData.me)
        }

        func login(recoveryKey: String) async throws -> User {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            setRecoveryPhrase(recoveryKey)
            return MockData.me
        }

        func savedRecoveryKey() -> String? {
            recoveryKey
        }

        func clearRecoveryKey() {
            setRecoveryPhrase(nil)
        }

        func clearCredentials() {
            setRecoveryPhrase(nil)
        }

        func recoveryPhrase() -> String? {
            phrase
        }
    }
#endif
