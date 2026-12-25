@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootLinkPreviewObserver: NSObject, ClientLinkPreviewListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (LinkPreviewState) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (LinkPreviewState) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onLinkPreviewUpdated(_ linkPreviewJSON: Data?) {
        guard let linkPreviewJSON else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let state = try await BloomRootJSON.decode(LinkPreviewState.self, from: linkPreviewJSON)
                await MainActor.run { update(state) }
            } catch {
                Logger.bloom.error("link preview listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
