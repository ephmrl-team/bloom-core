import Foundation

@MainActor
public extension BloomManager {
    func linkPreviewState(chatID: Int) -> LinkPreviewState? {
        linkPreviewStates[chatID]
    }

    internal func handleLinkPreviewUpdate(_ state: LinkPreviewState) {
        guard state.chatId > 0 else { return }
        if state.status == .idle {
            linkPreviewStates[state.chatId] = nil
        } else {
            linkPreviewStates[state.chatId] = state
        }
    }
}
