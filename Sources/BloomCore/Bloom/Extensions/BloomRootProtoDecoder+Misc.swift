import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeUnsentMessages(_ data: Data) throws -> [UnsentMessage] {
        var reader = BloomRootProtoReader(data)
        var messages: [UnsentMessage] = []
        while let field = try reader.nextField() {
            guard field.number == 1, field.wireType == 2 else {
                try reader.skipField(field)
                continue
            }
            var sub = try reader.readMessage()
            messages.append(try decodeUnsentMessage(&sub))
        }
        return messages
    }

    static func decodeUnsentMessage(_ reader: inout BloomRootProtoReader) throws -> UnsentMessage {
        var id: Int64 = 0
        var chatID = 0
        var replyTo: Int?
        var content = ""
        var attachments: [MediaAttachment] = []
        var preview: LinkPreview?
        var clientMessageID = ""
        var timestampValue: Int64 = 0
        var createdAt = Date.distantPast
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): id = try reader.readInt64()
            case (2, 0): chatID = Int(try reader.readInt64())
            case (3, 0): replyTo = Int(try reader.readInt64())
            case (4, 2): content = try reader.readString()
            case (5, 2):
                var sub = try reader.readMessage()
                attachments.append(try decodeAttachment(&sub))
            case (6, 2):
                var sub = try reader.readMessage()
                preview = try decodeLinkPreview(&sub)
            case (7, 2): clientMessageID = try reader.readString()
            case (8, 0): timestampValue = try reader.readInt64()
            case (9, 2):
                var sub = try reader.readMessage()
                createdAt = try timestamp(&sub)
            default: try reader.skipField(field)
            }
        }
        return UnsentMessage(
            id: id,
            chatId: chatID,
            replyTo: replyTo,
            content: content,
            attachments: attachments,
            preview: preview,
            clientMessageId: clientMessageID,
            timestamp: timestampValue,
            createdAt: createdAt
        )
    }

    static func decodeUnsentResendResult(_ data: Data) throws -> UnsentResendResult {
        var reader = BloomRootProtoReader(data)
        var sent: [DecryptedMessageWithReply] = []
        var failed: [UnsentResendResult.Failure] = []
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2):
                var sub = try reader.readMessage()
                sent.append(try decodeMessageWithReply(&sub))
            case (2, 2):
                var sub = try reader.readMessage()
                failed.append(try decodeUnsentFailure(&sub))
            default: try reader.skipField(field)
            }
        }
        return UnsentResendResult(sent: sent, failed: failed)
    }

    static func decodeUnsentFailure(_ reader: inout BloomRootProtoReader) throws -> UnsentResendResult.Failure {
        var id: Int64 = 0
        var chatID = 0
        var error = ""
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 0): id = try reader.readInt64()
            case (2, 0): chatID = Int(try reader.readInt64())
            case (3, 2): error = try reader.readString()
            default: try reader.skipField(field)
            }
        }
        return UnsentResendResult.Failure(id: id, chatId: chatID, error: error)
    }

    static func decodeMemory(_ data: Data) throws -> BloomRootMemory {
        var reader = BloomRootProtoReader(data)
        var values = [UInt64](repeating: 0, count: 13)
        while let field = try reader.nextField() {
            guard (1...13).contains(field.number), field.wireType == 0 else {
                try reader.skipField(field)
                continue
            }
            values[field.number - 1] = try reader.readVarint()
        }
        return BloomRootMemory(
            heapAlloc: values[0],
            heapInuse: values[1],
            heapIdle: values[2],
            heapReleased: values[3],
            heapSys: values[4],
            stackInuse: values[5],
            stackSys: values[6],
            mspanInuse: values[7],
            mcacheInuse: values[8],
            buckHashSys: values[9],
            gcSys: values[10],
            otherSys: values[11],
            sys: values[12]
        )
    }

    static func decodeRotateRecoveryKey(_ data: Data) throws -> String {
        var reader = BloomRootProtoReader(data)
        var rawKey = ""
        while let field = try reader.nextField() {
            if field.number == 1, field.wireType == 2 {
                rawKey = try reader.readString()
            } else {
                try reader.skipField(field)
            }
        }
        return rawKey
    }
}
