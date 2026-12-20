@preconcurrency import BloomRoot
import Foundation

final class BloomRootConnectionListener: NSObject, ClientConnectionListenerProtocol, @unchecked Sendable {
    private let onChange: @MainActor @Sendable (Bool) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onChange: @escaping @MainActor @Sendable (Bool) -> Void) {
        self.queue = queue
        self.onChange = onChange
    }

    func onConnected() {
        let change = onChange
        queue.enqueue {
            await MainActor.run { change(true) }
        }
    }

    func onDisconnected() {
        let change = onChange
        queue.enqueue {
            await MainActor.run { change(false) }
        }
    }
}
