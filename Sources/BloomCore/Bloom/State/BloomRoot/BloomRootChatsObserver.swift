@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootChatsObserver: NSObject, MobileChatsListenerProtocol, @unchecked Sendable {
    private let onUpdate: @MainActor @Sendable ([ChatResponse]) -> Void
    private let queue: BloomRootEventQueue

    init(queue: BloomRootEventQueue, onUpdate: @escaping @MainActor @Sendable ([ChatResponse]) -> Void) {
        self.queue = queue
        self.onUpdate = onUpdate
    }

    func onChatsUpdated(_ chatsProto: Data?) {
        guard let chatsProto else { return }

        let update = onUpdate
        queue.enqueue {
            do {
                let chats = try BloomRootProtoDecoder.decodeChatList(chatsProto)
                await MainActor.run { update(chats) }
            } catch {
                Logger.bloom.error("chats listener decode failed: \(error, privacy: .private)")
            }
        }
    }
}
