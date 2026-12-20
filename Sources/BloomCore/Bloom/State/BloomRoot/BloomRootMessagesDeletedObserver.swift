@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesDeletedObserver: NSObject, ClientMessagesDeletedListenerProtocol, @unchecked Sendable {
    private let onDeleted: @MainActor @Sendable (MessageDeletedEvent) -> Void
    private let queue: BloomRootEventQueue

    init(
        queue: BloomRootEventQueue,
        onDeleted: @escaping @MainActor @Sendable (MessageDeletedEvent) -> Void
    ) {
        self.queue = queue
        self.onDeleted = onDeleted
    }

    func onMessagesDeleted(_ messagesDeletedJSON: Data?) {
        guard let messagesDeletedJSON else { return }

        let deleted = onDeleted
        queue.enqueue {
            do {
                let event = try await BloomRootJSON.decode(
                    MessageDeletedEvent.self,
                    from: messagesDeletedJSON
                )
                await MainActor.run { deleted(event) }
            } catch {
                Logger.bloom.error("messages deleted listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
