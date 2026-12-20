//
//  BloomManager+Profile.swift
//  Bloom
//

import Foundation
import OSLog

public extension BloomManager {
    /// Saves the profile and mirrors the result into the open chat list, which keeps its own copy.
    @discardableResult
    func updateProfile(username: String, displayName: String?, description: String?) async -> Bool {
        let request = EditRequest(
            username: username,
            hasUsername: true,
            displayName: displayName ?? "",
            hasDisplayName: true,
            description: description ?? "",
            hasDescription: true
        )

        do {
            let user = try await backend.editUser(request)
            currentUser = user
            conversations = conversations.map { chat in
                guard chat.recipient?.id == user.id else { return chat }
                var chat = chat
                chat.recipient = user
                return chat
            }
            return true
        } catch {
            Logger.bloom.error("profile edit failed: \(error, privacy: .private)")
            return false
        }
    }

    /// Uploads a new avatar and mirrors the updated user into the open chat list.
    @discardableResult
    func updateAvatar(data: Data, contentType: String) async -> User? {
        do {
            let user = try await backend.uploadAvatar(data: data, contentType: contentType)
            currentUser = user
            conversations = conversations.map { chat in
                guard chat.recipient?.id == user.id else { return chat }
                var chat = chat
                chat.recipient = user
                return chat
            }
            return user
        } catch {
            Logger.bloom.error("avatar upload failed: \(error, privacy: .private)")
            return nil
        }
    }
}
