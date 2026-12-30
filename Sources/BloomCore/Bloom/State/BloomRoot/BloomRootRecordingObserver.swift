@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootRecordingObserver: NSObject, MobileRecordingListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable (RecordingUpdateEvent) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable (RecordingUpdateEvent) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onRecordingUpdated(_ recordingProto: Data?) {
        guard let recordingProto else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let event = try BloomRootProtoDecoder.decodeRecordingUpdateEvent(recordingProto)
                await MainActor.run { update(event) }
            } catch {
                Logger.bloom.error("recording listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
