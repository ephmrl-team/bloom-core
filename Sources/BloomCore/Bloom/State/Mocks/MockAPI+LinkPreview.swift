//
//  MockAPI+LinkPreview.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    public extension MockAPI {
        func updateLinkPreview(chatID: Int, text: String) async throws -> LinkPreviewState {
            try failIfNeeded()
            guard let url = firstURL(in: text) else {
                return try await cancelLinkPreview(chatID: chatID)
            }
            if let existing = featureState.linkPreviews[chatID], existing.url == url {
                return existing
            }
            let host = URL(string: url)?.host() ?? url
            let state = LinkPreviewState(
                chatId: chatID,
                url: url,
                status: .ready,
                preview: LinkPreview(url: url, title: host, siteName: host)
            )
            featureState.linkPreviews[chatID] = state
            onLinkPreviewUpdate?(state)
            return state
        }

        func getLinkPreview(chatID: Int) async throws -> LinkPreviewState {
            featureState.linkPreviews[chatID]
                ?? LinkPreviewState(chatId: chatID, status: .idle)
        }

        func cancelLinkPreview(chatID: Int) async throws -> LinkPreviewState {
            let idle = LinkPreviewState(chatId: chatID, status: .idle)
            guard featureState.linkPreviews.removeValue(forKey: chatID) != nil else { return idle }
            onLinkPreviewUpdate?(idle)
            return idle
        }

        private func firstURL(in text: String) -> String? {
            text.split(whereSeparator: \.isWhitespace)
                .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)]}")) }
                .first { $0.hasPrefix("https://") || $0.hasPrefix("http://") }
        }
    }
#endif
