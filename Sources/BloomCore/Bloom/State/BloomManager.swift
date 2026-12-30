//
//  BloomManager.swift
//  Bloom
//

import Foundation
import Observation
import OSLog

@Observable
@MainActor
public final class BloomManager {
    public static var bloomRootVersion: String {
        BloomRootClient.version
    }

    public enum Startup {
        case starting
        case ready
        case failed
    }

    public var currentUser: User?
    public var conversations: [ChatResponse] = []
    public private(set) var startup: Startup = .starting
    public private(set) var startupError: String?
    public var hasRestoredSession = false
    public var hasLoadedChats = false
    public var hasChatListError = false
    public var isPinLimitReached = false
    public private(set) var isConnected = false
    public var typingChatIDs: Set<Int> = []
    public var recordingChatIDs: Set<Int> = []
    public internal(set) var mediaUploadProgress: [String: Double] = [:]
    /// Async link preview state per chat, fed by bloom-root's listener.
    public internal(set) var linkPreviewStates: [Int: LinkPreviewState] = [:]
    /// Last known draft text per chat, kept in sync with the composer.
    public internal(set) var drafts: [Int: String] = [:]
    @ObservationIgnored var draftsLoaded: Set<Int> = []

    @ObservationIgnored public let backend: any BloomAPI
    @ObservationIgnored private let trustStore: FingerprintTrustStore
    @ObservationIgnored var typingExpiryTasks: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored var recordingExpiryTasks: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored var pendingUploadProgressIDs: [String] = []
    @ObservationIgnored var uploadFileProgressID: [String: String] = [:]
    @ObservationIgnored public weak var activeMessagesStore: MessagesStore?
    /// Kept after the chat closes so the profile can estimate the export size.
    @ObservationIgnored public weak var lastMessagesStore: MessagesStore?
    @ObservationIgnored nonisolated(unsafe) var pushTokenObserver: NSObjectProtocol?
    @ObservationIgnored private var chatsDecodeGeneration = 0
    @ObservationIgnored private var startTask: Task<Void, Never>?
    @ObservationIgnored private var isSyncingChats = false
    public var nextPendingChatID = -1
    public var pendingChats: [Int: ChatResponse] = [:]

    public var recoveryKeySaveFailed: Bool {
        backend.recoveryKeySaveFailed
    }

    public func acknowledgeRecoveryKeySaveFailure() {
        backend.clearRecoveryKeySaveFailure()
    }

    func clearTrustStore() {
        trustStore.clearAll()
    }

    public func bloomRootMemory() async -> BloomRootMemory {
        await backend.bloomRootMemory()
    }

    public func bloomRootLogURL() -> URL? {
        backend.bloomRootLogURL()
    }

    public func freeMemory() {
        backend.freeMemory()
    }

    public init(backend: any BloomAPI, trustStore: FingerprintTrustStore = .shared) {
        self.backend = backend
        self.trustStore = trustStore
        isConnected = backend.isConnected

        backend.onUserUpdate = { [weak self] user in self?.currentUser = user }

        backend.onConnectionUpdate = { [weak self] connected in
            guard let self, isSyncingChats else { return }
            let wasConnected = isConnected
            isConnected = connected
            if !connected {
                clearTyping()
                clearRecording()
            }

            if connected, !wasConnected {
                registerPushTokenIfPossible()
                if let store = activeMessagesStore {
                    Task { await store.sync() }
                }
            }
        }

        backend.onMessageUpdate = { [weak self] message in self?.handleIncomingMessage(message) }
        backend.onMessagesSeen = { [weak self] event in self?.handleMessagesSeen(event) }
        backend.onMessagesDeleted = { [weak self] event in self?.handleMessagesDeleted(event) }
        backend.onTypingUpdate = { [weak self] event in self?.handleTypingUpdate(event) }
        backend.onLinkPreviewUpdate = { [weak self] state in self?.handleLinkPreviewUpdate(state) }
        backend.onRecordingUpdate = { [weak self] event in self?.handleRecordingUpdate(event) }
        backend.onMediaProgress = { [weak self] event in self?.handleMediaProgress(event) }

        observePushTokenChanges()

        startTask = makeStartTask()
    }

    private func makeStartTask() -> Task<Void, Never> {
        Task { [weak self] in
            guard let self else { return }
            await self.runStart()
        }
    }

    deinit {
        if let pushTokenObserver {
            NotificationCenter.default.removeObserver(pushTokenObserver)
        }
    }

    public func start() async {
        if let startTask {
            await startTask.value
            return
        }
        let task = makeStartTask()
        startTask = task
        await task.value
    }

    func waitForStartup() async {
        if let startTask {
            await startTask.value
        }
    }

    private func runStart() async {
        defer { startTask = nil }
        startup = .starting
        startupError = nil
        do {
            try await backend.initialize()
        } catch {
            Logger.bloom.error("backend failed to start: \(error, privacy: .private)")
            startupError = error.localizedDescription
            startup = .failed
            return
        }

        await restoreSession()

        startup = .ready
    }

    /// A missing or expired session is a normal state: the app opens on the welcome screen.
    private func restoreSession() async {
        guard let data = try? await backend.restoreSession() else { return }

        do {
            let user = try await BloomRootJSON.decode(User.self, from: data)
            hasRestoredSession = true
            setupSession(user: user)
        } catch {
            Logger.bloom.error("restored session decode failed: \(error, privacy: .private)")
        }
    }

    public func setupSession(user: User) {
        currentUser = user
        backend.startUserUpdates()
        startSyncingChats()
        registerPushTokenIfPossible()
    }

    private func startSyncingChats() {
        hasLoadedChats = false
        hasChatListError = false
        clearTyping()
        clearRecording()
        isSyncingChats = true
        backend.onChatsUpdate = { [weak self] data in
            self?.parseAndSetChats(data)
        }
        backend.startSync()
        isConnected = backend.isConnected
    }

    public func stopSyncingChats() {
        isSyncingChats = false
        backend.stopSync()
        backend.onChatsUpdate = nil
        isConnected = false
        clearTyping()
        clearRecording()
        linkPreviewStates = [:]
    }

    public func reconnectConnection() {
        guard isSyncingChats else { return }
        Task { [weak self] in
            guard let self, isSyncingChats else { return }
            await backend.reconnectWebSocket()
        }
    }

    private func parseAndSetChats(_ data: Data) {
        applyChats(data)
    }

    private func applyChats(_ data: Data) {
        chatsDecodeGeneration &+= 1
        let generation = chatsDecodeGeneration
        Task { [weak self] in
            do {
                let chats = try await BloomRootJSON.decode([ChatResponse].self, from: data)
                guard let self, chatsDecodeGeneration == generation else { return }
                conversations = ChatOrdering.sorted(chats)
                hasChatListError = false
                hasLoadedChats = true
            } catch {
                guard let self, chatsDecodeGeneration == generation else { return }
                hasChatListError = true
                hasLoadedChats = true
                Logger.bloom.error("chat list decode failed: \(error, privacy: .private)")
            }
        }
    }
}
