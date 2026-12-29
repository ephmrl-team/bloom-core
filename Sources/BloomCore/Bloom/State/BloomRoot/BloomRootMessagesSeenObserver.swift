@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesSeenObserver: NSObject, MobileMessagesSeenListenerProtocol, @unchecked Sendable {
    private let onSeen: @MainActor @Sendable (MessageSeenEvent) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onSeen: @escaping @MainActor @Sendable (MessageSeenEvent) -> Void) {
        self.queue = queue
        self.onSeen = onSeen
    }

    func onMessagesSeen(_ messagesSeenProto: Data?) {
        guard let messagesSeenProto else { return }

        let seen = onSeen
        queue.enqueue {
            do {
                let event = try BloomRootProtoDecoder.decodeMessageSeenEvent(messagesSeenProto)
                await MainActor.run { seen(event) }
            } catch {
                Logger.bloom.error("messages seen listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
