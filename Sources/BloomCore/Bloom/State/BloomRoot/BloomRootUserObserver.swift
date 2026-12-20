import BloomRoot
import Foundation
import OSLog

final class BloomRootUserObserver: NSObject, ClientUserListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (User) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (User) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onUserUpdated(_ userJSON: Data?) {
        guard let data = userJSON else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let user = try await BloomRootJSON.decode(User.self, from: data)
                await MainActor.run { update(user) }
            } catch {
                Logger.bloom.error("user update decode failed: \(error, privacy: .private)")
            }
        }
    }
}
