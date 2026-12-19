//
//  MessageRow.swift
//  Bloom
//

import Foundation

/// One line of the message list. Flat on purpose: a bubble keeps its identity when older messages
/// are prepended into the group above it, which a group keyed by its first message cannot do.
public nonisolated enum MessageRow: Identifiable, Equatable, Sendable {
    case day(date: Date, title: String)
    case message(item: MessageItem, isGroupStart: Bool, isGroupEnd: Bool)

    public nonisolated enum RowID: Hashable, Sendable {
        case day(Date)
        case message(UUID)
    }

    public var id: RowID {
        switch self {
        case let .day(date, _):
            .day(date)
        case let .message(item, _, _):
            .message(item.renderID)
        }
    }

    public var isDay: Bool {
        if case .day = self {
            return true
        }
        return false
    }
}

public extension MessageRow {
    /// A changed row with the spacing context the feed measures it in.
    nonisolated struct Update: Sendable {
        public let row: MessageRow
        public let afterDay: Bool
    }
}
