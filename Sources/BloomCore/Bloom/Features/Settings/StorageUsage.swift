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
    public var caches: Int64
    public var httpStorages: Int64
    public var splashBoard: Int64
    public var photos: Int64
    public var videos: Int64
    public var chatsCount: Int
    public var documentsCount: Int
    public var mediaCount: Int
    public var cacheCount: Int
    public var cachesCount: Int
    public var httpStoragesCount: Int
    public var splashBoardCount: Int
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
        deviceCapacity: Int64 = 0,
        caches: Int64 = 0,
        httpStorages: Int64 = 0,
        splashBoard: Int64 = 0,
        cachesCount: Int = 0,
        httpStoragesCount: Int = 0,
        splashBoardCount: Int = 0
    ) {
        self.chats = chats
        self.documents = documents
        self.media = media
        self.cache = cache
        self.caches = caches
        self.httpStorages = httpStorages
        self.splashBoard = splashBoard
        self.photos = photos
        self.videos = videos
        self.chatsCount = chatsCount
        self.documentsCount = documentsCount
        self.mediaCount = mediaCount
        self.cacheCount = cacheCount
        self.cachesCount = cachesCount
        self.httpStoragesCount = httpStoragesCount
        self.splashBoardCount = splashBoardCount
        self.deviceAvailable = deviceAvailable
        self.deviceCapacity = deviceCapacity
    }

    public var total: Int64 {
        chats + documents + media + cache + caches + httpStorages + splashBoard
    }

    public var fileCount: Int {
        chatsCount + documentsCount + mediaCount + cacheCount
            + cachesCount + httpStoragesCount + splashBoardCount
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

    public var formattedCaches: String {
        Self.format(caches)
    }

    public var formattedHTTPStorages: String {
        Self.format(httpStorages)
    }

    public var formattedSplashBoard: String {
        Self.format(splashBoard)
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

    public var formattedCachesCount: String {
        String(localized: "\(cachesCount) files")
    }

    public var formattedHTTPStoragesCount: String {
        String(localized: "\(httpStoragesCount) files")
    }

    public var formattedSplashBoardCount: String {
        String(localized: "\(splashBoardCount) files")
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
