import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func unsentMessages(chatID: Int) async -> [UnsentMessage] {
        do {
            return try await backend.getUnsentMessages(chatID: chatID)
        } catch {
            Logger.bloom.error("unsent messages load failed: \(error, privacy: .public)")
            return []
        }
    }

    @discardableResult
    func deleteUnsentMessage(id: Int64) async -> Bool {
        do {
            try await backend.deleteUnsentMessage(id: id)
            return true
        } catch {
            Logger.bloom.error("unsent message delete failed: \(error, privacy: .public)")
            return false
        }
    }

    func resendUnsentMessage(id: Int64) async -> DecryptedMessageWithReply? {
        do {
            return try await backend.resendUnsentMessage(id: id)
        } catch {
            Logger.bloom.error("unsent message resend failed: \(error, privacy: .public)")
            return nil
        }
    }

    func resendUnsentMessages(chatID: Int) async -> UnsentResendResult? {
        do {
            return try await backend.resendUnsentMessages(chatID: chatID)
        } catch {
            Logger.bloom.error("unsent messages resend failed: \(error, privacy: .public)")
            return nil
        }
    }
}
