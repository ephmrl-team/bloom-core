import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func logout() async {
        await unregisterPushToken()

        stopSyncingChats()
        backend.stopUserUpdates()
        backend.clearCredentials()
        conversations = []
        currentUser = nil
        hasChatListError = false
        nextPendingChatID = -1
        pendingChats = [:]
        hasRestoredSession = false
        hasLoadedChats = false
        activeMessagesStore = nil
        lastMessagesStore = nil
        clearTrustStore()
    }

    func resetSavedRecoveryKey() {
        backend.clearRecoveryKey()
    }

    func registerUser() async -> (user: User?, mnemonic: String?) {
        await waitForStartup()
        do {
            let result = try await backend.register()
            setupSession(user: result.user)
            return (result.user, result.recoveryPhrase)
        } catch {
            Logger.bloom.error("register failed: \(error, privacy: .private)")
            return (nil, nil)
        }
    }

    func loginUser(recoveryKey: String? = nil) async -> User? {
        await waitForStartup()
        guard let key = recoveryKey ?? backend.savedRecoveryKey() else { return nil }

        do {
            let user = try await backend.login(recoveryKey: key)
            setupSession(user: user)
            return user
        } catch {
            Logger.bloom.error("login failed: \(error, privacy: .private)")
            return nil
        }
    }

    func checkSession() -> Bool {
        backend.savedRecoveryKey() != nil
    }

    func recoveryPhrase() -> String? {
        backend.recoveryPhrase()
    }

    func resetRecoveryPhrase() async throws -> String {
        await waitForStartup()
        return try await backend.rotateRecoveryKey()
    }

    func searchUsers(_ query: String) async throws -> [User] {
        try await backend.searchUsers(query: query)
    }

    func user(id: String) async -> User? {
        do {
            return try await backend.user(id: id)
        } catch {
            Logger.bloom.error("user load failed: \(error, privacy: .private)")
            return nil
        }
    }

    func user(username: String) async -> User? {
        do {
            return try await backend.userByUsername(username)
        } catch {
            Logger.bloom.error("user load failed: \(error, privacy: .private)")
            return nil
        }
    }

    func freshUser(id: String) async -> User? {
        do {
            return try await backend.freshUser(id: id)
        } catch {
            Logger.bloom.error("fresh user load failed: \(error, privacy: .private)")
            return nil
        }
    }

    func openChat(with user: User) async -> Int? {
        if let existing = conversations.first(where: { $0.recipient?.id == user.id }) {
            return existing.id
        }
        if let pending = pendingChats.values.first(where: { $0.recipient?.id == user.id }) {
            return pending.id
        }

        let tempID = nextPendingChatID
        nextPendingChatID -= 1
        let rawChat = RawChat(
            id: tempID,
            members: [user],
            handshake: nil,
            title: nil,
            type: "direct",
            createdAt: .now, isMuted: nil
        )
        let chat = ChatResponse(rawChat: rawChat, me: currentUser, recipient: user)
        pendingChats[tempID] = chat
        return tempID
    }
}
