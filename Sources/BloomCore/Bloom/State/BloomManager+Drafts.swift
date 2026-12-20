import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func draft(chatID: Int) async -> Draft? {
        do {
            return try await backend.getDraft(chatID: chatID)
        } catch {
            Logger.bloom.error("draft load failed: \(error, privacy: .private)")
            return nil
        }
    }

    @discardableResult
    func saveDraft(chatID: Int, content: String) async -> Draft? {
        do {
            return try await backend.saveDraft(chatID: chatID, content: content)
        } catch {
            Logger.bloom.error("draft save failed: \(error, privacy: .private)")
            return nil
        }
    }

    @discardableResult
    func deleteDraft(chatID: Int) async -> Bool {
        do {
            try await backend.deleteDraft(chatID: chatID)
            return true
        } catch {
            Logger.bloom.error("draft delete failed: \(error, privacy: .private)")
            return false
        }
    }
}
