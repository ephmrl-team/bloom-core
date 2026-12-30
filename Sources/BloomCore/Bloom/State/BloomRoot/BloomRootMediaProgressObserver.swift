@preconcurrency import BloomRoot
import Foundation

final class BloomRootMediaProgressObserver: NSObject, MobileMediaProgressListenerProtocol, @unchecked Sendable {
    private let onProgress: @MainActor @Sendable (MediaProgressEvent) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onProgress: @escaping @MainActor @Sendable (MediaProgressEvent) -> Void) {
        self.queue = queue
        self.onProgress = onProgress
    }

    func onMediaProgress(
        _ progressType: String?,
        fileID: String?,
        received: Int64,
        total: Int64
    ) {
        let event = MediaProgressEvent(
            type: progressType ?? "",
            fileID: fileID ?? "",
            received: received,
            total: total
        )
        let update = onProgress
        queue.enqueue {
            await MainActor.run { update(event) }
        }
    }
}
