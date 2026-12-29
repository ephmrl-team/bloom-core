@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootLinkPreviewObserver: NSObject, MobileLinkPreviewListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (LinkPreviewState) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (LinkPreviewState) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onLinkPreviewUpdated(_ linkPreviewProto: Data?) {
        guard let linkPreviewProto else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let state = try BloomRootProtoDecoder.decodeLinkPreviewState(linkPreviewProto)
                await MainActor.run { update(state) }
            } catch {
                Logger.bloom.error("link preview listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
