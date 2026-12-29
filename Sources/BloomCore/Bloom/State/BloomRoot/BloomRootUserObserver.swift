@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootUserObserver: NSObject, MobileUserListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (User) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (User) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onUserUpdated(_ userProto: Data?) {
        guard let userProto else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let user = try BloomRootProtoDecoder.decodeUser(userProto)
                await MainActor.run { update(user) }
            } catch {
                Logger.bloom.error("user update decode failed: \(error, privacy: .private)")
            }
        }
    }
}
