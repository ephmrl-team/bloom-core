//
//  MessagesStore+Replace.swift
//  BloomCore
//

import DequeModule
import Foundation

@MainActor
public extension MessagesStore {
    func replaceItem(at index: Int, with item: MessageItem) {
        let old = data[index]
        let resolved = normalizeReplyMetadata(for: resolveThreadRoot(for: item))
        data[index] = resolved
        updateIndexesForReplace(old: old, new: resolved, at: index)
        // shortcut: pending→confirmed keeps the day and author, so its group edges do not move.
        guard old.me == resolved.me,
              old.replyToID == resolved.replyToID, old.threadRootID == resolved.threadRootID,
              old.replyToID == nil || old.threadRootID != nil,
              old.renderID == resolved.renderID,
              Calendar.current.isDate(old.sentAt, inSameDayAs: resolved.sentAt),
              let rowIndex = rowIndexByRenderID[old.renderID],
              case let .message(_, isGroupStart, isGroupEnd) = rows[rowIndex]
        else {
            rebuildRows()
            return
        }
        rows[rowIndex] = .message(item: resolved, isGroupStart: isGroupStart, isGroupEnd: isGroupEnd)
        publishReplacedRow(at: rowIndex, morphing: old.isTyping && !resolved.isTyping)
    }

    private func publishReplacedRow(at rowIndex: Int, morphing: Bool) {
        guard morphing else {
            var updates = [rowUpdate(at: rowIndex)]
            appendReplacedRootUpdate(at: rowIndex, to: &updates)
            publish(updates: updates, typingMorph: false)
            return
        }
        guard rowIndex == rows.count - 1 else {
            rebuildRows()
            return
        }
        var updates: [MessageRow.Update] = []
        if let previous = MessageGrouping.regroupTail(&rows) {
            updates.append(rowUpdate(at: previous))
        }
        updates.append(rowUpdate(at: rowIndex))
        appendReplacedRootUpdate(at: rowIndex, to: &updates)
        publish(updates: updates, typingMorph: true)
    }

    private func appendReplacedRootUpdate(at rowIndex: Int, to updates: inout [MessageRow.Update]) {
        guard case let .message(item, _, _) = rows[rowIndex] else { return }
        appendRootUpdate(for: item, to: &updates)
    }
}
