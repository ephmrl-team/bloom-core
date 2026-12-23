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
        let folders = ["Chats", "Documents", "Media", "Cache", "Caches", "HTTPStorages", "SplashBoard"]
        let files = ["chat.db", "doc.txt", "photo.bin", "temp.bin", "avatar.bin", "http.bin", "snapshot.bin"]
        let sizes = [2048, 1024, 1024, 512, 768, 640, 896]
        for index in folders.indices {
            let folder = root.appendingPathComponent(folders[index], isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(repeating: 1, count: sizes[index]).write(to: folder.appendingPathComponent(files[index]))
        }
        locations = StorageLocations(
            chats: root.appendingPathComponent("Chats", isDirectory: true),
            documents: root.appendingPathComponent("Documents", isDirectory: true),
            media: root.appendingPathComponent("Media", isDirectory: true),
            cache: root.appendingPathComponent("Cache", isDirectory: true),
            caches: root.appendingPathComponent("Caches", isDirectory: true),
            httpStorages: root.appendingPathComponent("HTTPStorages", isDirectory: true),
            splashBoard: root.appendingPathComponent("SplashBoard", isDirectory: true),
            volume: root
        )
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
            deviceCapacity: 1000,
            caches: 50,
            httpStorages: 25,
            splashBoard: 75,
            cachesCount: 1,
            httpStoragesCount: 1,
            splashBoardCount: 2
        )

        #expect(usage.total == 1150)
        #expect(usage.fileCount == 14)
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
        #expect(usage.cachesCount == 1)
        #expect(usage.httpStoragesCount == 1)
        #expect(usage.splashBoardCount == 1)
        #expect(usage.chats > 0)
        #expect(usage.documents > 0)
        #expect(usage.media > 0)
        #expect(usage.cache > 0)
        #expect(usage.caches > 0)
        #expect(usage.httpStorages > 0)
        #expect(usage.splashBoard > 0)
        #expect(
            usage.total == usage.chats + usage.documents + usage.media + usage.cache
                + usage.caches + usage.httpStorages + usage.splashBoard
        )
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
        #expect(after.cachesCount == 1)
        #expect(after.httpStoragesCount == 1)
        #expect(after.splashBoardCount == 1)
    }

    @Test("Clearing new library buckets removes only those buckets")
    func clearingLibraryBuckets() async throws {
        let fixture = try StorageFixture()
        defer { fixture.cleanup() }

        await StorageUsageReader.clear([.caches, .httpStorages, .splashBoard], locations: fixture.locations)

        let after = await StorageUsageReader.read(locations: fixture.locations)
        #expect(after.caches == 0)
        #expect(after.httpStorages == 0)
        #expect(after.splashBoard == 0)
        #expect(after.chats > 0)
        #expect(after.documents > 0)
        #expect(after.cache > 0)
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
