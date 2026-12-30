//
//  MessagesStore+ReplyPreview.swift
//  Bloom
//

import Foundation

@MainActor
extension MessagesStore {
    /// Quoted text for a reply target; attachments without a caption still get a readable label.
    nonisolated static func replyPreview(for target: MessageItem) -> String {
        MessageItem.replyPreview(content: target.content, attachments: target.attachments)
    }
}
