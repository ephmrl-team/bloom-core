//
//  StorageLocations.swift
//  Bloom
//

import Foundation

/// The four local storage buckets measured by `StorageUsageReader`.
public nonisolated struct StorageLocations: Equatable, Sendable {
    public var chats: URL?
    public var documents: URL?
    public var media: URL?
    public var cache: URL?
    public var volume: URL

    public init(
        chats: URL? = nil,
        documents: URL? = nil,
        media: URL? = nil,
        cache: URL? = nil,
        volume: URL
    ) {
        self.chats = chats
        self.documents = documents
        self.media = media
        self.cache = cache
        self.volume = volume
    }

    /// The database directory, Documents, the app's future media folder and tmp.
    public static func standard(manager: FileManager = .default) -> StorageLocations {
        let applicationSupport = manager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first
        let bloomSupport = applicationSupport?.appendingPathComponent("Bloom", isDirectory: true)
        return StorageLocations(
            chats: applicationSupport?.appendingPathComponent("BloomRoot", isDirectory: true),
            documents: manager.urls(for: .documentDirectory, in: .userDomainMask).first,
            media: bloomSupport?.appendingPathComponent("Media", isDirectory: true),
            cache: manager.temporaryDirectory,
            volume: URL(fileURLWithPath: NSHomeDirectory())
        )
    }
}
