import Foundation
import OSLog

@MainActor
public extension MessagesStore {
    func loadDraft() async -> String {
        guard chatID > 0, let backend else { return "" }
        do {
            let content = try await backend.getDraft(chatID: chatID).content
            onDraftChanged?(chatID, content.isEmpty ? nil : content)
            return content
        } catch {
            Logger.bloom.error("draft load failed: \(error, privacy: .private)")
            return ""
        }
    }

    @discardableResult
    func saveDraft(_ content: String) async -> Bool {
        guard chatID > 0, let backend else { return false }
        do {
            _ = try await backend.saveDraft(chatID: chatID, content: content)
            onDraftChanged?(chatID, content.isEmpty ? nil : content)
            return true
        } catch {
            Logger.bloom.error("draft save failed: \(error, privacy: .private)")
            return false
        }
    }

    @discardableResult
    func deleteDraft() async -> Bool {
        guard chatID > 0, let backend else { return false }
        do {
            try await backend.deleteDraft(chatID: chatID)
            onDraftChanged?(chatID, nil)
            return true
        } catch {
            Logger.bloom.error("draft delete failed: \(error, privacy: .private)")
            return false
        }
    }
}
