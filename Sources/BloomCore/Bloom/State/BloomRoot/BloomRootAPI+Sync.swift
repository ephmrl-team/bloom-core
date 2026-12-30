@preconcurrency import BloomRoot
import Foundation

@MainActor
extension BloomRootAPI {
    func startUserUpdates() {
        guard userObserver == nil else { return }

        userGeneration &+= 1
        let generation = userGeneration
        let observer = BloomRootUserObserver(queue: eventQueue) { [weak self] user in
            guard let self, userGeneration == generation else { return }
            onUserUpdate?(user)
        }
        userObserver = observer
        client.registerUserListener(observer)
    }

    func stopUserUpdates() {
        userGeneration &+= 1
        client.unregisterUserListener()
        userObserver = nil
    }

    func startSync() {
        guard chatsObserver == nil else { return }

        syncGeneration &+= 1
        let generation = syncGeneration
        registerConnectionUpdates(generation: generation)
        registerChatsUpdates(generation: generation)
        registerMessagesUpdates(generation: generation)
        registerMessagesSeenUpdates(generation: generation)
        registerMessagesDeletedUpdates(generation: generation)
        registerTypingUpdates(generation: generation)
        registerLinkPreviewUpdates(generation: generation)
        registerRecordingUpdates(generation: generation)
        registerMediaProgress(generation: generation)
        client.startChatsSync()
        refreshConnection(generation: generation)
        refreshChats(generation: generation)
    }

    private func registerChatsUpdates(generation: Int) {
        let chats = BloomRootChatsObserver(queue: eventQueue) { [weak self] in
            self?.deliverChats($0, generation: generation)
        }
        chatsObserver = chats
        client.registerChatsListener(chats)
    }

    private func registerMessagesUpdates(generation: Int) {
        let messages = BloomRootMessagesObserver(queue: eventQueue) { [weak self] message in
            guard let self, syncGeneration == generation else { return }
            onMessageUpdate?(message)
        }
        messagesObserver = messages
        client.registerMessagesListener(messages)
    }

    private func registerTypingUpdates(generation: Int) {
        let typing = BloomRootTypingObserver(queue: eventQueue) { [weak self] event in
            guard let self, syncGeneration == generation else { return }
            onTypingUpdate?(event)
        }
        typingObserver = typing
        client.registerTypingListener(typing)
    }

    private func registerLinkPreviewUpdates(generation: Int) {
        let previews = BloomRootLinkPreviewObserver(queue: eventQueue) { [weak self] state in
            guard let self, syncGeneration == generation else { return }
            onLinkPreviewUpdate?(state)
        }
        linkPreviewObserver = previews
        client.registerLinkPreviewListener(previews)
    }

    private func registerRecordingUpdates(generation: Int) {
        let recording = BloomRootRecordingObserver(queue: eventQueue) { [weak self] event in
            guard let self, syncGeneration == generation else { return }
            onRecordingUpdate?(event)
        }
        recordingObserver = recording
        client.registerRecordingListener(recording)
    }

    private func registerMediaProgress(generation: Int) {
        let progress = BloomRootMediaProgressObserver(queue: eventQueue) { [weak self] event in
            guard let self, syncGeneration == generation else { return }
            onMediaProgress?(event)
        }
        mediaProgressObserver = progress
        client.registerProgressListener(progress)
    }

    private func registerConnectionUpdates(generation: Int) {
        let connection = BloomRootConnectionListener(queue: eventQueue) { [weak self] connected in
            guard let self, syncGeneration == generation else { return }
            cachedConnected = connected
            onConnectionUpdate?(connected)
            // Connected after a failed first fetch: ask again instead of leaving the list on its skeleton.
            if connected, !hasReceivedChats {
                refreshChats(generation: generation)
            }
        }
        connectionObserver = connection
        client.registerConnectionListener(connection)
    }

    private func refreshConnection(generation: Int) {
        refreshConnectionTask?.cancel()
        refreshConnectionTask = Task { [weak self] in
            guard let self else { return }
            let connected = (try? await client.run { client, _ in client.isWebSocketConnected() }) ?? false
            guard !Task.isCancelled, syncGeneration == generation else { return }
            cachedConnected = connected
            onConnectionUpdate?(connected)
        }
    }

    func stopSync() {
        syncGeneration &+= 1
        refreshChatsTask?.cancel()
        refreshChatsTask = nil
        refreshConnectionTask?.cancel()
        refreshConnectionTask = nil
        client.stopChatsSync()
        hasReceivedChats = false
        client.unregisterChatsListener()
        chatsObserver = nil
        client.unregisterMessagesListener()
        messagesObserver = nil
        client.unregisterMessagesSeenListener()
        messagesSeenObserver = nil
        client.unregisterMessagesDeletedListener()
        messagesDeletedObserver = nil
        client.unregisterTypingListener()
        typingObserver = nil
        client.unregisterLinkPreviewListener()
        linkPreviewObserver = nil
        client.unregisterRecordingListener()
        recordingObserver = nil
        client.unregisterProgressListener()
        mediaProgressObserver = nil
        client.unregisterConnectionListener()
        connectionObserver = nil
        cachedConnected = false
        onConnectionUpdate?(false)
    }

    private func registerMessagesSeenUpdates(generation: Int) {
        let seen = BloomRootMessagesSeenObserver(queue: eventQueue) { [weak self] event in
            guard let self, syncGeneration == generation else { return }
            onMessagesSeen?(event)
        }
        messagesSeenObserver = seen
        client.registerMessagesSeenListener(seen)
    }

    private func registerMessagesDeletedUpdates(generation: Int) {
        let deleted = BloomRootMessagesDeletedObserver(queue: eventQueue) { [weak self] event in
            guard let self, syncGeneration == generation else { return }
            onMessagesDeleted?(event)
        }
        messagesDeletedObserver = deleted
        client.registerMessagesDeletedListener(deleted)
    }

    private func deliverChats(_ data: Data, generation: Int) {
        guard syncGeneration == generation else { return }
        hasReceivedChats = true
        onChatsUpdate?(data)
    }

    private func refreshChats(generation: Int) {
        refreshChatsTask?.cancel()
        refreshChatsTask = Task { [weak self] in
            guard let self else { return }

            do {
                let data = try await client.getChatsData()
                guard !Task.isCancelled else { return }
                deliverChats(data, generation: generation)
            } catch {
                guard !Task.isCancelled, Self.isNotFound(error) else { return }
                deliverChats(Data("[]".utf8), generation: generation)
            }
        }
    }
}
