//
//  MessagesStore+ReplyPreview.swift
//  Bloom
//

import Foundation

@MainActor
extension MessagesStore {
    /// Quoted text for a reply target; attachments without a caption still get a readable label.
    nonisolated static func replyPreview(for target: MessageItem) -> String {
        if !target.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return target.content
        }
        if target.attachments.contains(where: { $0.kind == "voice" }) {
            return String(localized: "Voice message")
        }
        return target.content
    }
}
