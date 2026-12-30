//
//  MessagesStore+Mutations.swift
//  Bloom
//

import DequeModule
import Foundation

@MainActor
public extension MessagesStore {
    func replaceAll(_ items: [MessageItem]) {
        data = Deque(items)
        rebuildRows()
    }

    func appendItem(_ item: MessageItem) {
        // The typing bubble stays under a message sent while the peer is typing.
        if !item.isTyping, data.last?.isTyping == true {
            appendBeforeTyping(item)
        } else {
            appendResolved(item)
        }
    }

    private func appendResolved(_ item: MessageItem) {
        let oldCount = rows.count
        let oldLastID = rows.last?.id
        let oldLastWasDay = rows.last?.isDay == true
        let resolved = appendTracked(item)
        updateRowIndex(startingAt: max(0, oldCount - 1))
        var updates = rowUpdates(in: max(0, oldCount - 1) ..< rows.count)
        appendRootUpdate(for: resolved, to: &updates)
        var removed: [MessageRow.RowID] = []
        if oldLastWasDay, let oldLastID, rows.count < 2 || rows[rows.count - 2].id != oldLastID {
            removed.append(oldLastID)
        }
        publish(updates: updates, removed: removed, structureChanged: true)
    }

    private func appendTracked(_ item: MessageItem) -> MessageItem {
        let resolved = normalizeReplyMetadata(for: resolveThreadRoot(for: item))
        data.append(resolved)
        dataIndexByID[resolved.id] = data.count - 1
        noteClientID(resolved, at: data.count - 1)
        if !resolved.me, resolved.id > 0 {
            lastIncomingID = resolved.id
        }
        MessageGrouping.append(resolved, to: &rows)
        return resolved
    }

    func prependItems(_ items: [MessageItem]) {
        guard !items.isEmpty else { return }
        let oldCount = rows.count
        let oldFirstMessageID = rows.first(where: { !$0.isDay })?.id
        let insertedCount = items.count
        data.prepend(contentsOf: items)
        dataIndexByID = dataIndexByID.mapValues { $0 + insertedCount }
        clientIndexByID = clientIndexByID.mapValues { $0 + insertedCount }
        for (index, item) in items.enumerated() {
            dataIndexByID[item.id] = index
            noteClientID(item, at: index)
        }
        if lastIncomingID == 0 {
            lastIncomingID = items.last(where: { !$0.me && $0.id > 0 })?.id ?? 0
        }
        for index in 0 ..< insertedCount {
            let item = data[index]
            let resolved = normalizeReplyMetadata(for: resolveThreadRoot(for: item))
            if resolved != item {
                data[index] = resolved
            }
        }
        let resolvedItems = Array(data.prefix(insertedCount))
        let newRenderIDs = Set(resolvedItems.map(\.renderID))
        let newReplyIDs = Set(resolvedItems.filter { $0.replyToID != nil }.map(\.id))
        if !newReplyIDs.isEmpty {
            let oldNeedsResolution = data.indices.dropFirst(insertedCount).contains { index in
                let item = data[index]
                guard item.id > 0, item.replyToID != nil else { return false }
                guard let rootID = item.threadRootID else { return true }
                return newReplyIDs.contains(rootID)
            }
            if oldNeedsResolution {
                let changed = resolveThreadRootsInPlace()
                guard changed.isSubset(of: newRenderIDs) else {
                    rebuildRows()
                    return
                }
            }
        }
        let insertedRowCount = MessageGrouping.prepend(resolvedItems, to: &rows)
        let shift = rows.count - oldCount
        if shift != 0 {
            rowIndexByRenderID = rowIndexByRenderID.mapValues { $0 + shift }
        }
        for index in 0 ..< insertedRowCount {
            if case let .message(item, _, _) = rows[index] {
                rowIndexByRenderID[item.renderID] = index
            }
        }
        var updates = prependUpdates(oldCount: oldCount, oldFirstMessageID: oldFirstMessageID)
        for item in resolvedItems {
            appendRootUpdate(for: item, to: &updates)
        }
        publish(updates: updates, structureChanged: true)
    }

    func removeItem(at index: Int) {
        let item = data[index]
        if index == data.count - 1, item.isTyping, rows.last?.id == .message(item.renderID) {
            removeTypingTail(item, at: index)
            return
        }
        data.remove(at: index)
        rebuildRows()
    }

    func removeItems(where predicate: (MessageItem) -> Bool) {
        data.removeAll(where: predicate)
        rebuildRows()
    }

    func rebuildRows() {
        normalizeAllReplyMetadata()
        resolveThreadRootsInPlace()
        rows = MessageGrouping.rows(from: data)
        rebuildRowIndex()
        rebuildIndexes()
        publishFull()
    }

    // MARK: - Private helpers

    private func appendBeforeTyping(_ item: MessageItem) {
        guard let typingIndex = dataIndexByID[Self.typingItemID], typingIndex == data.count - 1,
              data[typingIndex].isTyping
        else {
            data.insert(resolveThreadRoot(for: item), at: max(0, data.count - 1))
            rebuildRows()
            return
        }
        let oldCount = rows.count
        let oldDayID = rows.count >= 2 && rows[rows.count - 2].isDay ? rows[rows.count - 2].id : nil
        let typing = removeTypingForInsert(at: typingIndex)
        let resolved = appendTracked(item)
        _ = appendTracked(typing)
        let start = max(0, oldCount - 3)
        updateRowIndex(startingAt: start)
        var updates = rowUpdates(in: start ..< rows.count)
        appendRootUpdate(for: resolved, to: &updates)
        var removed: [MessageRow.RowID] = []
        if let oldDayID, !rows.suffix(4).contains(where: { $0.id == oldDayID }) {
            removed.append(oldDayID)
        }
        publish(updates: updates, removed: removed, structureChanged: true)
    }

    private func removeTypingForInsert(at index: Int) -> MessageItem {
        let typing = data.removeLast()
        dataIndexByID.removeValue(forKey: typing.id)
        if let clientID = typing.clientMessageId, clientIndexByID[clientID] == index {
            clientIndexByID.removeValue(forKey: clientID)
        }
        if rows.last?.id == .message(typing.renderID) {
            rows.removeLast()
            if rows.last?.isDay == true {
                rows.removeLast()
            }
            if let lastIndex = rows.indices.last,
               case let .message(previous, start, _) = rows[lastIndex]
            {
                rows[lastIndex] = .message(item: previous, isGroupStart: start, isGroupEnd: true)
            }
        }
        return typing
    }

    private func removeTypingTail(_ item: MessageItem, at index: Int) {
        data.removeLast()
        dataIndexByID.removeValue(forKey: item.id)
        if let clientID = item.clientMessageId, clientIndexByID[clientID] == index {
            clientIndexByID.removeValue(forKey: clientID)
        }
        rowIndexByRenderID.removeValue(forKey: item.renderID)
        rows.removeLast()
        var removed: [MessageRow.RowID] = [.message(item.renderID)]
        if rows.last?.isDay == true {
            if let dayID = rows.last?.id {
                removed.append(dayID)
            }
            rows.removeLast()
        }
        var updates: [MessageRow.Update] = []
        if let lastIndex = rows.indices.last,
           case let .message(previous, start, _) = rows[lastIndex]
        {
            rows[lastIndex] = .message(item: previous, isGroupStart: start, isGroupEnd: true)
            updates.append(rowUpdate(at: lastIndex))
        }
        publish(updates: updates, removed: removed, structureChanged: true)
    }

    private func prependUpdates(oldCount: Int, oldFirstMessageID: MessageRow.RowID?) -> [MessageRow.Update] {
        if oldCount == 0 {
            return rowUpdates(in: 0 ..< rows.count)
        }
        if let oldFirstMessageID, let boundary = rows.firstIndex(where: { $0.id == oldFirstMessageID }) {
            return rowUpdates(in: 0 ..< boundary + 1)
        }
        return rowUpdates(in: 0 ..< rows.count)
    }
}
