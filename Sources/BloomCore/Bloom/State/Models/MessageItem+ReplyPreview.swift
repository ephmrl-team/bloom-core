import Foundation

extension MessageItem {
    public nonisolated static func replyPreview(content: String, attachments: [MediaAttachment]) -> String {
        guard content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return content
        }
        if attachments.contains(where: { $0.kind == "voice" }) {
            return String(localized: "Voice message")
        }
        return attachments.isEmpty ? String(localized: "Message") : String(localized: "Photo")
    }

    nonisolated static func resolvedReplyPreview(_ message: DecryptedMessageWithReply, fallback: String?) -> String? {
        guard let replyTo = message.replyTo else { return fallback }
        if !replyTo.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return replyTo.content
        }
        if !replyTo.attachments.isEmpty {
            return replyPreview(content: replyTo.content, attachments: replyTo.attachments)
        }
        return fallback ?? replyPreview(content: "", attachments: [])
    }

    nonisolated static func resolvedThreadRootID(_ message: DecryptedMessageWithReply, fallback: Int?) -> Int? {
        let explicitRoot = validID(message.threadRootId)
            ?? validID(message.replyTo?.threadRootId)
            ?? validID(message.thread?.rootId)
        return explicitRoot ?? fallback ?? validID(message.replyTo?.id)
    }
}
