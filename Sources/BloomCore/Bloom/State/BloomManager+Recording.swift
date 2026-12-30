import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func isRecording(chatID: Int) -> Bool {
        recordingChatIDs.contains(chatID)
    }

    func handleRecordingUpdate(_ event: RecordingUpdateEvent) {
        guard event.chatId > 0 else { return }

        clearRecording(chatID: event.chatId)
        guard event.isRecording else { return }

        recordingChatIDs.insert(event.chatId)
        recordingExpiryTasks[event.chatId] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled, let self else { return }
            self.recordingChatIDs.remove(event.chatId)
            self.recordingExpiryTasks[event.chatId] = nil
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
