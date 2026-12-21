//
//  StorageUsageTests.swift
//  BloomCoreTests
//

@testable import BloomCore
import Foundation
import Testing

private struct StorageFixture {
    let root: URL
    let locations: StorageLocations

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("StorageUsageTests-\(UUID().uuidString)", isDirectory: true)
        let chats = root.appendingPathComponent("Chats", isDirectory: true)
        let documents = root.appendingPathComponent("Documents", isDirectory: true)
        let media = root.appendingPathComponent("Media", isDirectory: true)
        let cache = root.appendingPathComponent("Cache", isDirectory: true)
        for directory in [chats, documents, media, cache] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try Data(repeating: 1, count: 2048).write(to: chats.appendingPathComponent("chat.db"))
        try Data(repeating: 2, count: 1024).write(to: documents.appendingPathComponent("doc.txt"))
        try Data(repeating: 3, count: 1024).write(to: media.appendingPathComponent("photo.bin"))
        try Data(repeating: 4, count: 512).write(to: cache.appendingPathComponent("temp.bin"))
        locations = StorageLocations(chats: chats, documents: documents, media: media, cache: cache, volume: root)
    }

    func cleanup() {
        try? FileManager.default.removeItem(at: root)
    }
}

@Suite("StorageUsage")
struct StorageUsageTests {
    @Test("Total sums all four buckets and shares stay bounded")
    func totalsAndShares() {
        let usage = StorageUsage(
            chats: 400,
            documents: 100,
            media: 300,
            cache: 200,
            chatsCount: 2,
            documentsCount: 1,
            mediaCount: 3,
            cacheCount: 4,
            deviceAvailable: 600,
            deviceCapacity: 1000
        )

        #expect(usage.total == 1000)
        #expect(usage.fileCount == 10)
        #expect(usage.deviceUsageFraction == 1)
        #expect(StorageUsage(cache: 10, deviceCapacity: 0).deviceUsageFraction == 0)
        #expect(usage.temporary == 200)
        #expect(usage.temporaryCount == 4)
    }

    @Test("Reader measures every bucket")
    func readMeasuresEveryBucket() async throws {
        let fixture = try StorageFixture()
        defer { fixture.cleanup() }

        let usage = await StorageUsageReader.read(locations: fixture.locations)

        #expect(usage.chatsCount == 1)
        #expect(usage.documentsCount == 1)
        #expect(usage.mediaCount == 1)
        #expect(usage.cacheCount == 1)
        #expect(usage.chats > 0)
        #expect(usage.documents > 0)
        #expect(usage.media > 0)
        #expect(usage.cache > 0)
        #expect(usage.total == usage.chats + usage.documents + usage.media + usage.cache)
    }

    @Test("Clearing removes only cache")
    func clearingRemovesOnlyCache() async throws {
        let fixture = try StorageFixture()
        defer { fixture.cleanup() }

        await StorageUsageReader.clearCache(locations: fixture.locations)

        let after = await StorageUsageReader.read(locations: fixture.locations)
        #expect(after.cacheCount == 0)
        #expect(after.cache == 0)
        #expect(after.chatsCount == 1)
        #expect(after.documentsCount == 1)
        #expect(after.mediaCount == 1)
    }

    @Test("Media splits photos and videos and clears them separately")
    func mediaSplitsPhotosAndVideos() async throws {
        let fixture = try StorageFixture()
        defer { fixture.cleanup() }

        let media = fixture.root.appendingPathComponent("Media", isDirectory: true)
        try Data(repeating: 5, count: 128).write(to: media.appendingPathComponent("photo.jpg"))
        try Data(repeating: 6, count: 256).write(to: media.appendingPathComponent("clip.mp4"))

        let usage = await StorageUsageReader.read(locations: fixture.locations)
        #expect(usage.photos > 0)
        #expect(usage.videos > 0)

        await StorageUsageReader.clear([.photos], locations: fixture.locations)
        let after = await StorageUsageReader.read(locations: fixture.locations)
        #expect(after.photos == 0)
        #expect(after.videos > 0)
    }
}
