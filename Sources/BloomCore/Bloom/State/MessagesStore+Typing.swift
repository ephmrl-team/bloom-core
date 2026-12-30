import DequeModule
import OSLog

@MainActor
extension MessagesStore {
    /// Adds or removes the peer's typing bubble. The bubble is a regular row, so the feed animates
    /// it like a message and the next incoming message can reuse its identity.
    public func setPeerTyping(_ typing: Bool) {
        guard chatID >= 0 else { return }
        if typing {
            beginTyping()
        } else {
            endTyping()
        }
    }

    public func setPeerRecording(_ recording: Bool) {
        guard chatID >= 0 else { return }
        guard recording != peerIsRecording else { return }
        peerIsRecording = recording
        if recording {
            ensureTypingItem()
        } else if !peerIsTyping {
            scheduleTypingRemoval()
        }
    }

    private func beginTyping() {
        guard !peerIsTyping else { return }
        setPeerTypingState(true)
        ensureTypingItem()
    }

    private func ensureTypingItem() {
        typingRemovalTask?.cancel()
        typingRemovalTask = nil
        // A stop event keeps the bubble for a moment; a message can still morph it.
        guard dataIndexByID[Self.typingItemID] == nil else { return }
        let item = MessageItem(
            id: Self.typingItemID,
            content: "",
            date: "",
            me: false,
            isTyping: true
        )
        typingRenderID = item.renderID
        markAppearing(item.renderID)
        appendItem(item)
    }

    private func endTyping() {
        guard peerIsTyping else { return }
        setPeerTypingState(false)
        guard !peerIsRecording else { return }
        scheduleTypingRemoval()
    }

    private func scheduleTypingRemoval() {
        typingRemovalTask?.cancel()
        typingRemovalTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self else { return }
            self.removeTypingItem()
        }
    }

    private func removeTypingItem() {
        typingRemovalTask = nil
        guard !peerIsTyping, !peerIsRecording,
              let index = dataIndexByID[Self.typingItemID], data[index].isTyping
        else { return }
        if let renderID = typingRenderID {
            clearAppearing(renderID)
        }
        typingRenderID = nil
        removeItem(at: index)
    }

    public func startTyping() {
        guard chatID > 0, let backend else { return }
        let chatID = chatID

        Task {
            do {
                try await backend.startTyping(chatID: chatID)
            } catch {
                Logger.bloom.error("start typing failed: \(error, privacy: .private)")
            }
        }
    }

    public func stopTyping() {
        guard chatID > 0, let backend else { return }
        let chatID = chatID

        Task {
            do {
                try await backend.stopTyping(chatID: chatID)
            } catch {
                Logger.bloom.error("stop typing failed: \(error, privacy: .private)")
            }
        }
    }
}
