@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootTypingObserver: NSObject, ClientTypingListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (TypingUpdateEvent) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (TypingUpdateEvent) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onTypingUpdated(_ typingJSON: Data?) {
        guard let typingJSON else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let event = try await BloomRootJSON.decode(TypingUpdateEvent.self, from: typingJSON)
                await MainActor.run { update(event) }
            } catch {
                Logger.bloom.error("typing listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
