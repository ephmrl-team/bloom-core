//
//  RecordingLingerTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("Recording presence")
struct RecordingLingerTests {
    @Test("Keeps the recording indicator after stop until the voice message arrives")
    func keepsRecordingAfterStop() {
        let api = FakeAPI()
        let manager = BloomManager(backend: api)

        api.onRecordingUpdate?(RecordingUpdateEvent(
            type: "recording.update",
            chatId: 7,
            userId: "user_1",
            isRecording: true
        ))
        #expect(manager.isRecording(chatID: 7))

        api.onRecordingUpdate?(RecordingUpdateEvent(
            type: "recording.update",
            chatId: 7,
            userId: "user_1",
            isRecording: false
        ))
        #expect(manager.isRecording(chatID: 7))

        api.onMessageUpdate?(DecryptedMessageWithReply(
            message: DecryptedMessage(
                id: 1,
                chatId: 7,
                content: "",
                authorId: "user_1",
                timestamp: 0,
                createdAt: .now
            )
        ))
        #expect(!manager.isRecording(chatID: 7))
    }
}
