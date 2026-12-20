@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesObserver: NSObject, ClientMessagesListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (DecryptedMessageWithReply) -> Void
    private let queue: BloomRootEventQueue

    init(
        queue: BloomRootEventQueue,
        onUpdate: @escaping @MainActor @Sendable (DecryptedMessageWithReply) -> Void
    ) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onNewMessage(_ messageJSON: Data?) {
        guard let messageJSON else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let message = try await BloomRootJSON.decode(
                    DecryptedMessageWithReply.self,
                    from: messageJSON
                )
                await MainActor.run { update(message) }
            } catch {
                Logger.bloom.error("message listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
