//
//  StorageMediaReader.swift
//  Bloom
//

import Foundation
import UniformTypeIdentifiers

/// Measures the media folder and splits photos and videos by file type.
nonisolated enum StorageMediaReader {
    struct Measurement {
        static let zero = Measurement(bytes: 0, count: 0, photos: 0, videos: 0)

        let bytes: Int64
        let count: Int
        let photos: Int64
        let videos: Int64
    }

    enum Kind {
        case photo
        case video
        case other
    }

    static func measure(at url: URL?, manager: FileManager) -> Measurement {
        guard let url else { return .zero }
        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        guard let enumerator = manager.enumerator(at: url, includingPropertiesForKeys: keys) else {
            return .zero
        }
        var totals = Totals()
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true
            else { continue }
            let size = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
            totals.add(size, kind: mediaKind(of: fileURL))
        }
        return totals.measurement
    }

    private struct Totals {
        private var bytes: Int64 = 0
        private var count = 0
        private var photos: Int64 = 0
        private var videos: Int64 = 0

        mutating func add(_ size: Int64, kind: Kind) {
            bytes += size
            count += 1
            switch kind {
            case .photo:
                photos += size
            case .video:
                videos += size
            case .other:
                break
            }
        }

        var measurement: Measurement {
            Measurement(bytes: bytes, count: count, photos: photos, videos: videos)
        }
    }

    static func remove(in url: URL?, matching target: Kind, manager: FileManager) {
        guard let url,
              let enumerator = manager.enumerator(at: url, includingPropertiesForKeys: nil)
        else { return }

        var urls: [URL] = []
        for case let fileURL as URL in enumerator where mediaKind(of: fileURL) == target {
            urls.append(fileURL)
        }
        for fileURL in urls {
            try? manager.removeItem(at: fileURL)
        }
    }

    private static func mediaKind(of url: URL) -> Kind {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return .other }
        if type.conforms(to: .image) {
            return .photo
        }
        if type.conforms(to: .movie) || type.conforms(to: .video) {
            return .video
        }
        return .other
    }
}
