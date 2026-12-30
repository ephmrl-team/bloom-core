import DequeModule
import Foundation

@MainActor
public extension MessagesStore {
    @discardableResult
    func send(
        attachments: [MediaAttachment],
        caption: String = "",
        asReply: Bool = true
    ) -> Task<Bool, Never> {
        let body = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !attachments.isEmpty, let backend else { return Task { false } }

        let pendingID = nextPendingID
        nextPendingID -= 1
        let item = attachmentMessage(attachments, body: body, id: pendingID, asReply: asReply)
        markAppearing(item.renderID)
        appendItem(item)
        return Task {
            await deliver(item, backend: backend)
        }
    }

    @discardableResult
    func beginAttachmentUpload(
        _ attachment: MediaAttachment,
        caption: String = "",
        asReply: Bool = true
    ) -> Int? {
        let body = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let backend else { return nil }
        _ = backend
        let pendingID = nextPendingID
        nextPendingID -= 1
        let item = attachmentMessage([attachment], body: body, id: pendingID, asReply: asReply)
        markAppearing(item.renderID)
        appendItem(item)
        return pendingID
    }

    @discardableResult
    func completeAttachmentUpload(
        pendingID: Int,
        attachment: MediaAttachment
    ) async -> Bool {
        guard let backend, let index = dataIndexByID[pendingID] else { return false }
        let item = data[index].withAttachments([attachment])
        replaceItem(at: index, with: item)
        return await deliver(item, backend: backend)
    }

    func removePendingAttachment(id: Int) {
        guard let index = dataIndexByID[id], data.indices.contains(index) else { return }
        let item = data[index]
        clearAppearing(item.renderID)
        clearUnsent(item.id)
        removeItem(at: index)
    }

    func sendMessage(
        _ item: MessageItem,
        backend: any BloomAPI,
        replyToID: Int
    ) async throws -> DecryptedMessageWithReply {
        if item.attachments.isEmpty {
            return try await backend.sendMessage(
                chatID: chatID,
                content: item.content,
                clientMessageID: item.clientMessageId ?? "",
                replyToID: replyToID
            )
        }
        return try await backend.sendMessageWithAttachments(
            AttachmentMessageRequest(
                chatID: chatID,
                content: item.content,
                attachments: item.attachments,
                clientMessageID: item.clientMessageId ?? "",
                replyToID: replyToID
            )
        )
    }

    private func attachmentMessage(
        _ attachments: [MediaAttachment],
        body: String,
        id: Int,
        asReply: Bool
    ) -> MessageItem {
        let target = asReply ? replyTarget : nil
        if asReply {
            replyTarget = nil
        }
        let targetID = target.flatMap { $0.id > 0 ? $0.id : nil }
        let rootID = targetID.map { threadRoot(for: $0) } ?? (asReply ? threadRootID : nil)
        let replyToID = targetID ?? (asReply ? threadRootID : nil)
        let rootItem = rootID.flatMap { message(withID: $0) }
        let preview = targetID == nil
            ? (replyToID == rootID ? rootItem.map(Self.replyPreview(for:)) : nil)
            : target.map(Self.replyPreview(for:))
        return MessageItem(
            id: id,
            clientMessageId: UUID().uuidString,
            content: body,
            date: Self.formatted(.now),
            me: true,
            replyToID: replyToID,
            replyPreview: preview,
            threadRootID: rootID,
            attachments: attachments
        )
    }
}
