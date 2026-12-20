@preconcurrency import BloomRoot
import Foundation
import OSLog

final class BloomRootMessagesDeletedObserver: NSObject, ClientMessagesDeletedListenerProtocol, @unchecked Sendable {
    private let onDeleted: @MainActor (MessageDeletedEvent) -> Void

    init(onDeleted: @escaping @MainActor (MessageDeletedEvent) -> Void) {
        self.onDeleted = onDeleted
    }

    func onMessagesDeleted(_ messagesDeletedJSON: Data?) {
        guard let messagesDeletedJSON else { return }

        let deleted = onDeleted
        Task {
            do {
                let event = try await BloomRootJSON.decode(
                    MessageDeletedEvent.self,
                    from: messagesDeletedJSON
                )
                await MainActor.run { deleted(event) }
            } catch {
                Logger.bloom.error("messages deleted listener decode failed: \(error, privacy: .public)")
            }
        }
    }
}
