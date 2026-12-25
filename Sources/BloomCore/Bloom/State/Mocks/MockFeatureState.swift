//
//  MockFeatureState.swift
//  Bloom
//

#if DEBUG
    import Foundation

    struct MockFeatureState {
        var drafts: [Int: String] = [:]
        var unsent: [Int: [UnsentMessage]] = [:]
        var mediaFiles: [Int64: MediaFile] = [:]
        var nextMediaID: Int64 = 1
        var linkPreviews: [Int: LinkPreviewState] = [:]
    }
#endif
