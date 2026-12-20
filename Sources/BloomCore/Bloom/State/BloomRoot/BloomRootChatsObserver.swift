import BloomRoot
import Foundation

final class BloomRootChatsObserver: NSObject, ClientChatsListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (Data) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (Data) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onChatsUpdated(_ chatsJSON: Data?) {
        guard let data = chatsJSON else { return }

        let update = onUpdate
        queue.enqueue {
            await MainActor.run { update(data) }
        }
    }
}
