//
//  DraftAutosaver.swift
//  Bloom
//

import Foundation

/// Debounces draft saves and flushes them when the composer goes away.
@MainActor
public final class DraftAutosaver {
    private let store: MessagesStore
    private let delay: Duration
    private var task: Task<Void, Never>?
    private var hasDraft = false

    public init(store: MessagesStore, delay: Duration = .milliseconds(400)) {
        self.store = store
        self.delay = delay
    }

    public func load() async -> String {
        let draft = await store.loadDraft()
        guard !Task.isCancelled else { return "" }
        hasDraft = !draft.isEmpty
        return draft
    }

    public func contentChanged(_ text: String) {
        task?.cancel()
        let content = text
        let shouldDelete = content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard !shouldDelete || hasDraft else { return }
        let store = store
        let delay = delay
        task = Task { @MainActor [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            if shouldDelete {
                if await store.deleteDraft() {
                    self?.hasDraft = false
                }
            } else if await store.saveDraft(content) {
                self?.hasDraft = true
            }
        }
    }

    public func flush(_ text: String) {
        task?.cancel()
        task = nil
        let content = text
        let shouldDelete = content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard !shouldDelete || hasDraft else { return }
        let store = store
        Task { @MainActor [weak self] in
            if shouldDelete {
                if await store.deleteDraft() {
                    self?.hasDraft = false
                }
            } else if await store.saveDraft(content) {
                self?.hasDraft = true
            }
        }
    }

    public func deleteImmediately() {
        task?.cancel()
        task = nil
        hasDraft = false
        let store = store
        Task { @MainActor in
            await store.deleteDraft()
        }
    }
}
