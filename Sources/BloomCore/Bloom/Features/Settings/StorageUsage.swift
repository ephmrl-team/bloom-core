//
//  StorageUsage.swift
//  Bloom
//

import Foundation

public nonisolated struct StorageUsage: Equatable, Sendable {
    public var chats: Int64
    public var documents: Int64
    public var media: Int64
    public var cache: Int64
    public var photos: Int64
    public var videos: Int64
    public var chatsCount: Int
    public var documentsCount: Int
    public var mediaCount: Int
    public var cacheCount: Int
    public var deviceAvailable: Int64
    public var deviceCapacity: Int64

    public init(
        chats: Int64 = 0,
        documents: Int64 = 0,
        media: Int64 = 0,
        cache: Int64 = 0,
        photos: Int64 = 0,
        videos: Int64 = 0,
        chatsCount: Int = 0,
        documentsCount: Int = 0,
        mediaCount: Int = 0,
        cacheCount: Int = 0,
        deviceAvailable: Int64 = 0,
        deviceCapacity: Int64 = 0
    ) {
        self.chats = chats
        self.documents = documents
        self.media = media
        self.cache = cache
        self.photos = photos
        self.videos = videos
        self.chatsCount = chatsCount
        self.documentsCount = documentsCount
        self.mediaCount = mediaCount
        self.cacheCount = cacheCount
        self.deviceAvailable = deviceAvailable
        self.deviceCapacity = deviceCapacity
    }

    public var total: Int64 {
        chats + documents + media + cache
    }

    public var fileCount: Int {
        chatsCount + documentsCount + mediaCount + cacheCount
    }

    public var deviceUsageFraction: Double {
        guard deviceCapacity > 0 else { return 0 }
        return min(max(Double(total) / Double(deviceCapacity), 0), 1)
    }

    public var formattedChats: String {
        Self.format(chats)
    }

    public var formattedDocuments: String {
        Self.format(documents)
    }

    public var formattedMedia: String {
        Self.format(media)
    }

    public var formattedCache: String {
        Self.format(cache)
    }

    public var formattedTotal: String {
        Self.format(total)
    }

    public var formattedChatsCount: String {
        String(localized: "\(chatsCount) files")
    }

    public var formattedDocumentsCount: String {
        String(localized: "\(documentsCount) files")
    }

    public var formattedMediaCount: String {
        String(localized: "\(mediaCount) files")
    }

    public var formattedCacheCount: String {
        String(localized: "\(cacheCount) files")
    }

    public var formattedFileCount: String {
        String(localized: "\(fileCount) files")
    }

    public var temporary: Int64 {
        get { cache }
        set { cache = newValue }
    }

    public var temporaryCount: Int {
        get { cacheCount }
        set { cacheCount = newValue }
    }

    public var formattedTemporary: String {
        formattedCache
    }

    public var formattedTemporaryCount: String {
        formattedCacheCount
    }

    public static func format(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        return formatter.string(fromByteCount: bytes)
    }
}

/// Measures and clears the app's own storage buckets off the main actor.
public enum StorageUsageReader {
    public nonisolated static func read() async -> StorageUsage {
        await Task.detached(priority: .utility) {
            measure(locations: .standard(), manager: .default)
        }.value
    }

    public nonisolated static func read(locations: StorageLocations) async -> StorageUsage {
        await Task.detached(priority: .utility) {
            measure(locations: locations, manager: .default)
        }.value
    }

    public nonisolated static func clearCache() async {
        await clearCache(locations: .standard())
    }

    public nonisolated static func clearCache(locations: StorageLocations) async {
        await Task.detached(priority: .utility) {
            removeContents(of: locations.cache, manager: .default)
        }.value
    }

    public nonisolated static func clear(_ buckets: Set<StorageBucket>) async {
        await clear(buckets, locations: .standard())
    }

    public nonisolated static func clear(
        _ buckets: Set<StorageBucket>,
        locations: StorageLocations
    ) async {
        await Task.detached(priority: .utility) {
            let manager = FileManager.default
            if buckets.contains(.chats) {
                removeContents(of: locations.chats, manager: manager)
            }
            if buckets.contains(.documents) {
                removeContents(of: locations.documents, manager: manager)
            }
            if buckets.contains(.media) {
                removeContents(of: locations.media, manager: manager)
            } else {
                if buckets.contains(.photos) {
                    StorageMediaReader.remove(in: locations.media, matching: .photo, manager: manager)
                }
                if buckets.contains(.videos) {
                    StorageMediaReader.remove(in: locations.media, matching: .video, manager: manager)
                }
            }
            if buckets.contains(.cache) {
                removeContents(of: locations.cache, manager: manager)
            }
        }.value
    }

    public nonisolated static func clearTemporary() async {
        await clearCache()
    }

    private nonisolated static func measure(
        locations: StorageLocations,
        manager: FileManager
    ) -> StorageUsage {
        let chats = measure(at: locations.chats, manager: manager)
        let documents = measure(at: locations.documents, manager: manager)
        let media = StorageMediaReader.measure(at: locations.media, manager: manager)
        let cache = measure(at: locations.cache, manager: manager)
        let volume = try? locations.volume.resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]
        )

        return StorageUsage(
            chats: chats.bytes,
            documents: documents.bytes,
            media: media.bytes,
            cache: cache.bytes,
            photos: media.photos,
            videos: media.videos,
            chatsCount: chats.count,
            documentsCount: documents.count,
            mediaCount: media.count,
            cacheCount: cache.count,
            deviceAvailable: volume?.volumeAvailableCapacityForImportantUsage ?? 0,
            deviceCapacity: Int64(volume?.volumeTotalCapacity ?? 0)
        )
    }

    private nonisolated static func removeContents(of url: URL?, manager: FileManager) {
        guard let url else { return }
        let contents = (try? manager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: nil
        )) ?? []
        for item in contents {
            try? manager.removeItem(at: item)
        }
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
