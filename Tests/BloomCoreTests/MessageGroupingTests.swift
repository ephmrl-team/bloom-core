//
//  MessageGroupingTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Message grouping")
struct MessageGroupingTests {
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    private static func item(_ id: Int, minutes: Double, me: Bool = false) -> MessageItem {
        MessageItem(
            id: id,
            content: "message \(id)",
            date: "",
            sentAt: Date(timeIntervalSince1970: 1_700_000_000 + minutes * 60),
            me: me
        )
    }

    private static func typing(minutes: Double) -> MessageItem {
        MessageItem(
            id: MessagesStore.typingItemID,
            content: "",
            date: "",
            sentAt: Date(timeIntervalSince1970: 1_700_000_000 + minutes * 60),
            me: false,
            isTyping: true
        )
    }

    @Test("Older messages joining a group keep the row ids of the newer ones")
    func keepsRowIDsWhenPrepending() {
        let first = Self.item(2, minutes: 0)
        let second = Self.item(3, minutes: 1)
        let older = Self.item(1, minutes: -1)

        let page = MessageGrouping.rows(from: [first, second], calendar: Self.calendar)
        let extended = MessageGrouping.rows(from: [older, first, second], calendar: Self.calendar)

        let pageIDs = page.map(\.id)
        let extendedIDs = extended.map(\.id).filter { $0 != .message(older.renderID) }

        #expect(pageIDs == extendedIDs)
    }

    @Test("Marks the first and last message of a group")
    func marksGroupEdges() {
        let rows = MessageGrouping.rows(
            from: [Self.item(1, minutes: 0), Self.item(2, minutes: 1)],
            calendar: Self.calendar
        )

        guard case let .message(_, firstStart, firstEnd) = rows[1],
              case let .message(_, secondStart, secondEnd) = rows[2]
        else {
            Issue.record("expected two message rows after the day header")
            return
        }

        #expect(firstStart)
        #expect(!firstEnd)
        #expect(!secondStart)
        #expect(secondEnd)
    }

    @Test("Regrouping the tail joins a close previous message")
    func regroupTailJoinsCloseMessage() {
        var rows = MessageGrouping.rows(
            from: [Self.item(1, minutes: 0), Self.typing(minutes: 1)],
            calendar: Self.calendar
        )
        rows[2] = .message(item: Self.item(2, minutes: 1), isGroupStart: true, isGroupEnd: true)
        #expect(MessageGrouping.regroupTail(&rows, calendar: Self.calendar) == 1)
        guard case let .message(_, peerStart, peerEnd) = rows[1],
              case let .message(_, messageStart, messageEnd) = rows[2]
        else {
            Issue.record("expected two message rows after the day header")
            return
        }
        #expect(peerStart)
        #expect(!peerEnd)
        #expect(!messageStart)
        #expect(messageEnd)
    }

    @Test("Regrouping the tail splits a distant previous message")
    func regroupTailSplitsDistantMessage() {
        var rows = MessageGrouping.rows(
            from: [Self.item(1, minutes: 0), Self.typing(minutes: 10)],
            calendar: Self.calendar
        )
        rows[2] = .message(item: Self.item(2, minutes: 10), isGroupStart: true, isGroupEnd: true)
        #expect(MessageGrouping.regroupTail(&rows, calendar: Self.calendar) == nil)
        guard case let .message(_, messageStart, messageEnd) = rows[2] else {
            Issue.record("expected the morphed message at the tail")
            return
        }
        #expect(messageStart)
        #expect(messageEnd)
    }

    @Test("Typing placeholder is always its own group")
    func typingPlaceholderStartsGroup() {
        let peer = Self.item(1, minutes: 0)
        let typing = Self.typing(minutes: 1)
        let rows = MessageGrouping.rows(from: [peer, typing], calendar: Self.calendar)

        guard case let .message(_, peerStart, peerEnd) = rows[1],
              case let .message(_, typingStart, typingEnd) = rows[2]
        else {
            Issue.record("expected peer and typing rows after the day header")
            return
        }
        #expect(peerStart)
        #expect(peerEnd)
        #expect(typingStart)
        #expect(typingEnd)

        var appended = MessageGrouping.rows(from: [peer], calendar: Self.calendar)
        MessageGrouping.append(typing, to: &appended, calendar: Self.calendar)
        guard case let .message(_, appendStart, appendEnd) = appended[2] else {
            Issue.record("expected appended typing row")
            return
        }
        #expect(appendStart)
        #expect(appendEnd)
    }
}
