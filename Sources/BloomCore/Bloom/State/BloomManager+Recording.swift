import Foundation
import OSLog

private let recordingExpiryDelay: Duration = .seconds(8)
private let recordingStopGraceDelay: Duration = .seconds(3)

@MainActor
public extension BloomManager {
    func isRecording(chatID: Int) -> Bool {
        recordingChatIDs.contains(chatID)
    }

    func handleRecordingUpdate(_ event: RecordingUpdateEvent) {
        guard event.chatId > 0 else { return }

        guard event.isRecording else {
            // The stop event lands before the uploaded voice message; keep the indicator
            // alive for a moment so the bubble can morph straight into that message.
            guard recordingChatIDs.contains(event.chatId) else { return }
            scheduleRecordingExpiry(chatID: event.chatId, delay: recordingStopGraceDelay)
            return
        }

        clearRecording(chatID: event.chatId)
        recordingChatIDs.insert(event.chatId)
        scheduleRecordingExpiry(chatID: event.chatId, delay: recordingExpiryDelay)
    }

    private func scheduleRecordingExpiry(chatID: Int, delay: Duration) {
        recordingExpiryTasks[chatID]?.cancel()
        recordingExpiryTasks[chatID] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self else { return }
            self.recordingChatIDs.remove(chatID)
            self.recordingExpiryTasks[chatID] = nil
        }
    }

    func clearRecording(chatID: Int) {
        recordingExpiryTasks[chatID]?.cancel()
        recordingExpiryTasks[chatID] = nil
        recordingChatIDs.remove(chatID)
    }

    func clearRecording() {
        for task in recordingExpiryTasks.values {
            task.cancel()
        }
        recordingExpiryTasks.removeAll()
        recordingChatIDs.removeAll()
    }

    func startRecording(chatID: Int) async {
        guard chatID > 0 else { return }
        do {
            try await backend.startRecording(chatID: chatID)
        } catch {
            Logger.bloom.error("start recording failed: \(error, privacy: .private)")
        }
    }

    func stopRecording(chatID: Int) async {
        guard chatID > 0 else { return }
        do {
            try await backend.stopRecording(chatID: chatID)
        } catch {
            Logger.bloom.error("stop recording failed: \(error, privacy: .private)")
        }
    }

    func handleMediaProgress(_ event: MediaProgressEvent) {
        guard event.type == MediaProgressEvent.uploadType, event.total > 0 else { return }
        let progressID: String
        if let existing = uploadFileProgressID[event.fileID] {
            progressID = existing
        } else if let pending = pendingUploadProgressIDs.first {
            uploadFileProgressID[event.fileID] = pending
            progressID = pending
        } else {
            return
        }
        mediaUploadProgress[progressID] = event.progress
    }
}
