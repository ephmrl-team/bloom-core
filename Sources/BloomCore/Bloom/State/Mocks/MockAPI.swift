//
//  MockAPI.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    public final class MockAPI: BloomAPI {
        public var onChatsUpdate: (@MainActor (Data) -> Void)?
        public var onUserUpdate: (@MainActor (User) -> Void)?
        public var onConnectionUpdate: (@MainActor (Bool) -> Void)?
        public var onMessageUpdate: (@MainActor (DecryptedMessageWithReply) -> Void)?
        public var onMessagesSeen: (@MainActor (MessageSeenEvent) -> Void)?
        public var onMessagesDeleted: (@MainActor (MessageDeletedEvent) -> Void)?
        public var onTypingUpdate: (@MainActor (TypingUpdateEvent) -> Void)?
        public var onLinkPreviewUpdate: (@MainActor (LinkPreviewState) -> Void)?
        public var onRecordingUpdate: (@MainActor (RecordingUpdateEvent) -> Void)?
        public var onMediaProgress: (@MainActor (MediaProgressEvent) -> Void)?

        public var isConnected: Bool {
            scenario != .error
        }

        let scenario = MockScenario.current
        let latency = Duration.milliseconds(150)
        var recoveryKey: String?
        var phrase = MockData.mnemonic
        private var syncTask: Task<Void, Never>?
        private var voiceStatusTask: Task<Void, Never>?
        var messagesByChat: [Int: [DecryptedMessageWithReply]] = [:]
        var chatState = MockChatState()
        var featureState = MockFeatureState()
        public var blockedUserIDs: Set<String> = ProcessInfo.processInfo.arguments.contains("-MockBlockedUser")
            ? ["user_1"]
            : []
        public var me = MockData.me

        public init() {}
        public func initialize() async throws {}
        public func restoreSession() async throws -> Data? {
            nil
        }

        public func register() async throws -> (recoveryPhrase: String?, userJSON: Data) {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            setRecoveryPhrase(MockData.mnemonic)
            return try (phrase, MockData.encoded(MockData.me))
        }

        public func login(recoveryKey: String) async throws -> Data {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            setRecoveryPhrase(recoveryKey)
            return try MockData.encoded(MockData.me)
        }

        public func messages(
            chatID: Int, beforeID: Int, sourceType _: String
        ) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            let all = messages(for: chatID)
            return beforeID > 0
                ? Array(all.filter { $0.id < beforeID }.suffix(20))
                : Array(all.suffix(20))
        }

        public func syncMessages(chatID: Int, afterID: Int) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            return messages(for: chatID).filter { $0.id > afterID }
        }

        public func loadThreadMessages(_ page: ThreadPage) async throws -> [DecryptedMessageWithReply] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let all = messages(for: page.chatID)
            let rootID = all.first { $0.message.id == page.messageID }?.message.threadRootId ?? page.messageID
            var thread = all.filter { $0.message.id == rootID || $0.message.threadRootId == rootID }
            if page.beforeID > 0 {
                thread = thread.filter { $0.message.id < page.beforeID }
                return Array(thread.suffix(page.count))
            }
            if page.afterID > 0 {
                thread = thread.filter { $0.message.id > page.afterID }
            }
            return Array(thread.prefix(page.count))
        }

        public func markMessagesSeen(chatID _: Int, messageIDs _: [Int]) async throws {}

        public func sendMessage(
            chatID: Int,
            content: String,
            clientMessageID: String,
            replyToID: Int
        ) async throws -> DecryptedMessageWithReply {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            var stored = messages(for: chatID)
            let replyTo = stored.first { $0.message.id == replyToID }?.message
            let threadRootID = replyTo.map { $0.threadRootId ?? $0.id }
            let message = DecryptedMessageWithReply(
                message: DecryptedMessage(
                    id: (stored.last?.id ?? 0) + 1,
                    clientMessageId: clientMessageID,
                    threadRootId: threadRootID,
                    content: content,
                    authorId: MockData.me.id,
                    timestamp: Int64(Date().timeIntervalSince1970 * 1000),
                    createdAt: .now
                ),
                replyTo: replyTo
            )
            stored.append(message)
            messagesByChat[chatID] = stored
            return message
        }

        public func openChat(chatID _: Int) async throws {}

        public func closeChat(chatID _: Int) async throws {}

        public func startTyping(chatID _: Int) async throws {}

        public func stopTyping(chatID _: Int) async throws {}

        public func startRecording(chatID _: Int) async throws {}

        public func stopRecording(chatID _: Int) async throws {}

        public func searchUsers(query: String) async throws -> [User] {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let text = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? MockData.people : MockData.people.filter { user in
                user.username.lowercased().contains(text)
                    || (user.displayName ?? "").lowercased().contains(text)
            }
        }

        public func user(id: String) async throws -> User {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            guard let user = MockData.people.first(where: { $0.id == id }) ?? (id == me.id ? me : nil) else {
                throw BloomAPIError.missingPayload
            }
            return user
        }

        public func freshUser(id: String) async throws -> User {
            try await user(id: id)
        }

        public func createChat(with user: User) async throws -> ChatResponse {
            try await Task.sleep(for: latency)
            try failIfNeeded()

            let chat = MockData.chat(with: user)
            messagesByChat[chat.id] = MockData.messages(forChatID: chat.id)
            return ChatResponse(
                rawChat: RawChat(
                    id: chat.id,
                    members: nil,
                    handshake: nil,
                    title: chat.title,
                    type: chat.type,
                    createdAt: chat.createdAt,
                    isMuted: nil
                ),
                me: chat.me,
                recipient: chat.recipient,
                lastMessage: chat.lastMessage,
                chatFingerprint: chat.chatFingerprint
            )
        }

        public func setChatMuted(chatID: Int, isMuted: Bool) async throws {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            chatState.setMuted(chatID, isMuted)
            if let data = chatState.encodedChats() {
                onChatsUpdate?(data)
            }
        }

        public func setChatPinned(chatID: Int, isPinned: Bool) async throws {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            chatState.setPinned(chatID, isPinned)
            if let data = chatState.encodedChats() {
                onChatsUpdate?(data)
            }
        }

        public func savedRecoveryKey() -> String? {
            recoveryKey
        }

        public func clearRecoveryKey() {
            setRecoveryPhrase(nil)
        }

        public func clearCredentials() {
            setRecoveryPhrase(nil)
        }

        public func registerPushToken(token: String, environment: String) async throws {}

        public func unregisterPushToken(token: String) async throws {}

        public func recoveryPhrase() -> String? {
            phrase
        }

        public func startSync() {
            syncTask?.cancel()
            onConnectionUpdate?(isConnected)
            syncTask = Task { @MainActor in
                try? await Task.sleep(for: latency)
                guard !Task.isCancelled, let data = chatState.encodedChats() else { return }
                onChatsUpdate?(data)
            }
            if ProcessInfo.processInfo.arguments.contains("-MockVoiceStatus") {
                startVoiceStatusSimulation()
            }
        }

        private func startVoiceStatusSimulation() {
            voiceStatusTask?.cancel()
            voiceStatusTask = Task { @MainActor [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    for (chatID, userID) in [(1, "user_1"), (2, "user_2"), (4, "user_4")] {
                        onRecordingUpdate?(RecordingUpdateEvent(
                            type: "recording.update",
                            chatId: chatID,
                            userId: userID,
                            isRecording: true
                        ))
                    }
                    onTypingUpdate?(TypingUpdateEvent(
                        type: "typing.update",
                        chatId: 3,
                        userId: "user_3",
                        isTyping: true
                    ))
                    try? await Task.sleep(for: .seconds(2))
                }
            }
        }

        public func stopSync() {
            syncTask?.cancel()
            syncTask = nil
            voiceStatusTask?.cancel()
            voiceStatusTask = nil
            onConnectionUpdate?(false)
        }

        public func freeMemory() {}

        public func startUserUpdates() {}

        public func stopUserUpdates() {}

        func messages(for chatID: Int) -> [DecryptedMessageWithReply] {
            if let stored = messagesByChat[chatID] {
                return stored
            }

            let seeded = MockData.messages(forChatID: chatID)
            messagesByChat[chatID] = seeded
            return seeded
        }
    }
#endif
