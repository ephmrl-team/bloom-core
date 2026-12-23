//
//  StorageUsageReader.swift
//  Bloom
//

import Foundation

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
            remove(buckets, locations: locations, manager: .default)
        }.value
    }

    private nonisolated static func remove(
        _ buckets: Set<StorageBucket>,
        locations: StorageLocations,
        manager: FileManager
    ) {
        let targets: [(StorageBucket, URL?)] = [
            (.chats, locations.chats),
            (.documents, locations.documents),
            (.cache, locations.cache),
            (.caches, locations.caches),
            (.httpStorages, locations.httpStorages),
            (.splashBoard, locations.splashBoard),
        ]
        for (bucket, url) in targets where buckets.contains(bucket) {
            removeContents(of: url, manager: manager)
        }
        if buckets.contains(.media) {
            removeContents(of: locations.media, manager: manager)
        } else {
            removeMedia(buckets, locations: locations, manager: manager)
        }
    }

    private nonisolated static func removeMedia(
        _ buckets: Set<StorageBucket>,
        locations: StorageLocations,
        manager: FileManager
    ) {
        if buckets.contains(.photos) {
            StorageMediaReader.remove(in: locations.media, matching: .photo, manager: manager)
        }
        if buckets.contains(.videos) {
            StorageMediaReader.remove(in: locations.media, matching: .video, manager: manager)
        }
    }

    public nonisolated static func clearTemporary() async {
        await clearCache()
    }

    private nonisolated static func measure(
        locations: StorageLocations,
        manager: FileManager
    ) -> StorageUsage {
        let measured = Measurements(locations: locations, manager: manager)
        return StorageUsage(
            chats: measured.chats.bytes,
            documents: measured.documents.bytes,
            media: measured.media.bytes,
            cache: measured.cache.bytes,
            photos: measured.media.photos,
            videos: measured.media.videos,
            chatsCount: measured.chats.count,
            documentsCount: measured.documents.count,
            mediaCount: measured.media.count,
            cacheCount: measured.cache.count,
            deviceAvailable: measured.volume.available,
            deviceCapacity: measured.volume.capacity,
            caches: measured.caches.bytes,
            httpStorages: measured.httpStorages.bytes,
            splashBoard: measured.splashBoard.bytes,
            cachesCount: measured.caches.count,
            httpStoragesCount: measured.httpStorages.count,
            splashBoardCount: measured.splashBoard.count
        )
    }

    private nonisolated struct Measurements {
        let chats: (bytes: Int64, count: Int)
        let documents: (bytes: Int64, count: Int)
        let media: StorageMediaReader.Measurement
        let cache: (bytes: Int64, count: Int)
        let caches: (bytes: Int64, count: Int)
        let httpStorages: (bytes: Int64, count: Int)
        let splashBoard: (bytes: Int64, count: Int)
        let volume: (available: Int64, capacity: Int64)

        init(locations: StorageLocations, manager: FileManager) {
            chats = measure(at: locations.chats, manager: manager)
            documents = measure(at: locations.documents, manager: manager)
            media = StorageMediaReader.measure(at: locations.media, manager: manager)
            cache = measure(at: locations.cache, manager: manager)
            caches = measure(at: locations.caches, manager: manager)
            httpStorages = measure(at: locations.httpStorages, manager: manager)
            splashBoard = measure(at: locations.splashBoard, manager: manager)
            let values = try? locations.volume.resourceValues(
                forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]
            )
            volume = (
                values?.volumeAvailableCapacityForImportantUsage ?? 0,
                Int64(values?.volumeTotalCapacity ?? 0)
            )
        }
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
