import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func draft(chatID: Int) async -> Draft? {
        do {
            let draft = try await backend.getDraft(chatID: chatID)
            updateDraftCache(chatID: chatID, content: draft.content)
            return draft
        } catch {
            Logger.bloom.error("draft load failed: \(error, privacy: .private)")
            return nil
        }
    }

    @discardableResult
    func saveDraft(chatID: Int, content: String) async -> Draft? {
        do {
            let draft = try await backend.saveDraft(chatID: chatID, content: content)
            updateDraftCache(chatID: chatID, content: draft.content)
            return draft
        } catch {
            Logger.bloom.error("draft save failed: \(error, privacy: .private)")
            return nil
        }
    }

    @discardableResult
    func deleteDraft(chatID: Int) async -> Bool {
        do {
            try await backend.deleteDraft(chatID: chatID)
            updateDraftCache(chatID: chatID, content: "")
            return true
        } catch {
            Logger.bloom.error("draft delete failed: \(error, privacy: .private)")
            return false
        }
    }

    func refreshDrafts(chatIDs: [Int]? = nil) async {
        let ids = (chatIDs ?? conversations.map(\.id)).filter { $0 > 0 }
        let targets = ids.filter { !draftsLoaded.contains($0) }
        guard !targets.isEmpty else { return }
        for id in targets {
            draftsLoaded.insert(id)
        }
        await withTaskGroup(of: Void.self) { group in
            for id in targets {
                group.addTask { [weak self] in
                    _ = await self?.draft(chatID: id)
                }
            }
            await group.waitForAll()
        }
    }

    func updateDraftCache(chatID: Int, content: String) {
        guard chatID > 0 else { return }
        draftsLoaded.insert(chatID)
        if content.isEmpty {
            drafts[chatID] = nil
        } else {
            drafts[chatID] = content
        }
    }
}
