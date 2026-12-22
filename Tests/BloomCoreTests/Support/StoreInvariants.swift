//
//  StoreInvariants.swift
//  Bloom
//

@testable import BloomCore
import DequeModule
import Foundation
import Testing

struct MetadataSnapshot {
    let attachments: [MediaAttachment]
    let replyToID: Int?
    let replyPreview: String?
    let threadRootID: Int?
    let threadReplyCount: Int?
    let preview: LinkPreview?

    init(_ item: MessageItem) {
        attachments = item.attachments
        preview = item.preview
        replyToID = item.replyToID
        replyPreview = item.replyPreview
        threadRootID = item.threadRootID
        threadReplyCount = item.threadReplyCount
    }
}

func metadataSnapshot(_ store: MessagesStore) -> [UUID: MetadataSnapshot] {
    var snapshot: [UUID: MetadataSnapshot] = [:]
    for item in store.data {
        snapshot[item.renderID] = MetadataSnapshot(item)
    }
    return snapshot
}

func assertStoreInvariants(_ store: MessagesStore, before: [UUID: MetadataSnapshot] = [:]) {
    let messageRows = store.rows.compactMap { row -> MessageItem? in
        guard case let .message(item, _, _) = row else { return nil }
        return item
    }
    #expect(messageRows.map(\.renderID) == store.data.map(\.renderID))
    #expect(messageRows.map(\.id) == store.data.map(\.id))
    #expect(store.dataIndexByID == expectedDataIndexes(store.data))
    #expect(store.clientIndexByID == expectedClientIndexes(store.data))
    #expect(store.rowIndexByRenderID == expectedRowIndexes(store.rows))
    let confirmedIDs = store.data.filter { $0.id > 0 }.map(\.id)
    #expect(confirmedIDs == confirmedIDs.sorted())
    #expect(Set(confirmedIDs).count == confirmedIDs.count)
    assertMetadataPreserved(before, in: store)
}

private func expectedDataIndexes(_ items: some Sequence<MessageItem>) -> [Int: Int] {
    var indexes: [Int: Int] = [:]
    for (index, item) in items.enumerated() {
        indexes[item.id] = index
    }
    return indexes
}

private func expectedClientIndexes(_ items: some Sequence<MessageItem>) -> [String: Int] {
    var indexes: [String: Int] = [:]
    for (index, item) in items.enumerated() {
        if let clientID = item.clientMessageId, !clientID.isEmpty {
            indexes[clientID] = index
        }
    }
    return indexes
}

private func expectedRowIndexes(_ rows: [MessageRow]) -> [UUID: Int] {
    var indexes: [UUID: Int] = [:]
    for (index, row) in rows.enumerated() {
        if case let .message(item, _, _) = row {
            indexes[item.renderID] = index
        }
    }
    return indexes
}

private func assertMetadataPreserved(_ before: [UUID: MetadataSnapshot], in store: MessagesStore) {
    for item in store.data {
        guard let old = before[item.renderID] else { continue }
        if !old.attachments.isEmpty {
            #expect(item.attachments == old.attachments)
        }
        if let value = old.replyToID {
            #expect(item.replyToID == value)
        }
        if let value = old.replyPreview {
            #expect(item.replyPreview == value)
        }
        if let value = old.threadRootID {
            #expect(item.threadRootID == value)
        }
        if let value = old.threadReplyCount {
            #expect(item.threadReplyCount == value)
        }
        if let value = old.preview {
            #expect(item.preview == value)
        }
    }
}
