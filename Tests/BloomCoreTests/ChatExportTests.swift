//
//  ChatExportTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Chat export")
struct ChatExportTests {
    @Test("Exports the whole history when the store has not loaded yet")
    func exportsWithoutLoadedStore() async {
        let api = FakeAPI()
        api.syncResult = .success([Fixtures.message(id: 1), Fixtures.message(id: 2)])
        api.messagesResult = .success([])
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me", retryDelayMilliseconds: 0)

        let items = await store.exportMessages()

        #expect(items?.map(\.id) == [1, 2])
    }

    @Test("Returns nil instead of a partial export when a page fails")
    func refusesPartialExport() async {
        let api = FakeAPI()
        api.syncResult = .failure(StubError())
        api.messagesResult = .failure(StubError())
        let store = MessagesStore(chatID: 1, backend: api, currentUserID: "user_me", retryDelayMilliseconds: 0)

        let items = await store.exportMessages()

        #expect(items == nil)
    }

    @Test("The JSON file carries the messages")
    func jsonExport() throws {
        let file = try ChatExport.file(
            title: "Chat",
            format: .json,
            messages: [MessageItem(Fixtures.message(id: 1), currentUserID: "user_me")]
        )
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
        let messages = json?["messages"] as? [[String: Any]]
        #expect(messages?.count == 1)
        #expect(messages?.first?["text"] as? String == "hello")
    }

    @Test("Each export gets its own file that can be removed independently")
    func exportFilesAreIsolated() throws {
        let messages = [MessageItem(Fixtures.message(id: 1), currentUserID: "user_me")]
        let first = try ChatExport.file(title: "Chat", format: .json, messages: messages)
        let second = try ChatExport.file(title: "Chat", format: .text, messages: messages)

        #expect(first != second)
        ChatExport.removeFile(at: first)
        #expect(!FileManager.default.fileExists(atPath: first.path))
        #expect(!FileManager.default.fileExists(atPath: first.deletingLastPathComponent().path))
        #expect(FileManager.default.fileExists(atPath: second.path))
        ChatExport.removeFile(at: second)
    }

    @Test("Refuses to delete files outside the export directory")
    func refusesOutsideFile() throws {
        let sibling = FileManager.default.temporaryDirectory
            .appendingPathComponent("BloomExportsEvil-\(UUID().uuidString)", isDirectory: true)
        let file = sibling.appendingPathComponent("victim.txt")
        try FileManager.default.createDirectory(at: sibling, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: sibling) }
        try Data("secret".utf8).write(to: file)

        ChatExport.removeFile(at: file)

        #expect(FileManager.default.fileExists(atPath: file.path))
    }
}
