@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesDeletedObserver: NSObject, MobileMessagesDeletedListenerProtocol, @unchecked Sendable {
    private let onDeleted: @MainActor @Sendable (MessageDeletedEvent) -> Void
    private let queue: BloomRootEventQueue

    init(
        queue: BloomRootEventQueue,
        onDeleted: @escaping @MainActor @Sendable (MessageDeletedEvent) -> Void
    ) {
        self.queue = queue
        self.onDeleted = onDeleted
    }

    func onMessagesDeleted(_ messagesDeletedProto: Data?) {
        guard let messagesDeletedProto else { return }

        let deleted = onDeleted
        queue.enqueue {
            do {
                let event = try BloomRootProtoDecoder.decodeMessageDeletedEvent(messagesDeletedProto)
                await MainActor.run { deleted(event) }
            } catch {
                Logger.bloom.error("messages deleted listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
