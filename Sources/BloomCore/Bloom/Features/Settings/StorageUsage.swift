//
//  StorageUsage.swift
//  Bloom
//

import Foundation

public struct StorageUsage: Equatable, Sendable {
    public var documents: Int64 = 0
    public var temporary: Int64 = 0
    public var documentsCount: Int = 0
    public var temporaryCount: Int = 0
    public var deviceAvailable: Int64 = 0
    public var deviceCapacity: Int64 = 0

    public var total: Int64 {
        documents + temporary
    }

    public var fileCount: Int {
        documentsCount + temporaryCount
    }

    public var formattedDocuments: String {
        Self.format(documents)
    }

    public var formattedTemporary: String {
        Self.format(temporary)
    }

    public var formattedTotal: String {
        Self.format(total)
    }

    public var formattedDocumentsCount: String {
        String(localized: "\(documentsCount) files")
    }

    public var formattedTemporaryCount: String {
        String(localized: "\(temporaryCount) files")
    }

    public var formattedFileCount: String {
        String(localized: "\(fileCount) files")
    }

    public static func format(_ bytes: Int64) -> String {
        formatter.string(fromByteCount: bytes)
    }

    /// Built once: every storage row formats three sizes and `.file` keeps "0 KB" instead of "Zero KB".
    private static let formatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        return formatter
    }()
}

/// Measures and clears the app's own Documents and tmp directories off the main actor.
public enum StorageUsageReader {
    public nonisolated static func read() async -> StorageUsage {
        await Task.detached(priority: .utility) {
            let manager = FileManager.default
            let documents = measure(
                at: manager.urls(for: .documentDirectory, in: .userDomainMask).first,
                manager: manager
            )
            let temporary = measure(at: manager.temporaryDirectory, manager: manager)
            let volume = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(
                forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]
            )

            return StorageUsage(
                documents: documents.bytes,
                temporary: temporary.bytes,
                documentsCount: documents.count,
                temporaryCount: temporary.count,
                deviceAvailable: volume?.volumeAvailableCapacityForImportantUsage ?? 0,
                deviceCapacity: Int64(volume?.volumeTotalCapacity ?? 0)
            )
        }.value
    }

    public nonisolated static func clearTemporary() async {
        await Task.detached(priority: .utility) {
            let manager = FileManager.default
            let contents = (try? manager.contentsOfDirectory(
                at: manager.temporaryDirectory,
                includingPropertiesForKeys: nil
            )) ?? []
            for item in contents {
                try? manager.removeItem(at: item)
            }
        }.value
    }

    private nonisolated static func measure(
        at url: URL?,
        manager: FileManager
    ) -> (bytes: Int64, count: Int) {
        guard let url else { return (0, 0) }

        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        guard let enumerator = manager.enumerator(at: url, includingPropertiesForKeys: keys) else {
            return (0, 0)
        }

        var bytes: Int64 = 0
        var count = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true
            else { continue }
            bytes += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
            count += 1
        }
        return (bytes, count)
    }
}
