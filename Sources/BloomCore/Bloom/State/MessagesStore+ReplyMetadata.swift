//
//  MessagesStore+ReplyMetadata.swift
//  Bloom
//

import DequeModule
import Foundation

@MainActor
extension MessagesStore {
    /// Fills missing quote text from the loaded target and infers a missing parent from the thread root.
    func normalizeReplyMetadata(for item: MessageItem) -> MessageItem {
        normalizedReplyMetadata(for: item) { [self] id in message(withID: id) }
    }

    func normalizeAllReplyMetadata() {
        pendingReplyPreviews.removeAll(keepingCapacity: true)
        var byID: [Int: MessageItem] = [:]
        for item in data where item.id > 0 {
            byID[item.id] = item
        }
        for index in data.indices {
            let item = data[index]
            let normalized = normalizedReplyMetadata(for: item) { byID[$0] }
            if normalized != item {
                data[index] = normalized
            }
        }
    }

    /// Existing replies whose target just arrived get their real quote text instead of the placeholder.
    func backfillReplyPreviews(forTargetIDs targetIDs: Set<Int>) -> [MessageRow.Update] {
        var updates: [MessageRow.Update] = []
        for targetID in targetIDs where targetID > 0 {
            guard let waiters = pendingReplyPreviews.removeValue(forKey: targetID) else { continue }
            for renderID in waiters {
                guard let rowIndex = rowIndexByRenderID[renderID],
                      case let .message(old, isGroupStart, isGroupEnd) = rows[rowIndex],
                      old.replyToID != nil || old.threadRootID != nil
                else { continue }
                let normalized = normalizeReplyMetadata(for: old)
                guard normalized != old else { continue }
                if let dataIndex = dataIndexByID[old.id] {
                    data[dataIndex] = normalized
                }
                rows[rowIndex] = .message(
                    item: normalized,
                    isGroupStart: isGroupStart,
                    isGroupEnd: isGroupEnd
                )
                updates.append(rowUpdate(at: rowIndex))
            }
        }
        return updates
    }

    func appendBackfillReplyPreviews(forTargetIDs ids: [Int], to updates: inout [MessageRow.Update]) {
        let newUpdates = backfillReplyPreviews(forTargetIDs: Set(ids)).filter { update in
            !updates.contains(where: { $0.row.id == update.row.id })
        }
        updates.append(contentsOf: newUpdates)
    }

    private func normalizedReplyMetadata(
        for item: MessageItem,
        lookup: (Int) -> MessageItem?
    ) -> MessageItem {
        guard !item.isTyping else { return item }
        let replyToID = item.replyToID ?? item.threadRootID
        guard let replyToID else { return item }
        let placeholder = String(localized: "Message")
        let current = item.replyPreview?.trimmingCharacters(in: .whitespacesAndNewlines)
        let needsPreview = current == nil || current?.isEmpty == true || current == placeholder
        var preview = item.replyPreview
        if needsPreview {
            if let target = lookup(replyToID) {
                preview = Self.replyPreview(for: target)
            } else if let rootID = item.threadRootID, let root = lookup(rootID) {
                preview = Self.replyPreview(for: root)
            } else {
                preview = placeholder
                pendingReplyPreviews[replyToID, default: []].insert(item.renderID)
            }
        }
        guard replyToID != item.replyToID || preview != item.replyPreview else { return item }
        return item.withReplyMetadata(replyToID: replyToID, replyPreview: preview)
    }
}
