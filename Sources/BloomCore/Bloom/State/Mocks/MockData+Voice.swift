#if DEBUG
    import Foundation

    extension MockData {
        static func voicePreviewAttachment() -> MediaAttachment {
            MediaAttachment(
                id: "mock-voice-preview",
                kind: "voice",
                name: "voice.ogg",
                mimeType: "audio/ogg;codecs=opus",
                size: 1024,
                durationMs: 12000,
                waveform: Data((0 ..< 64).map { UInt8(40 + ($0 * 7) % 160) }),
                fileUrl: "mock://media/voice-preview",
                encryptedSize: 1024,
                chunkSize: 1 << 20
            )
        }
    }
#endif
