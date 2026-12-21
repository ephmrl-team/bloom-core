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
            mirrorUser(user)
            return true
        } catch {
            Logger.bloom.error("profile edit failed: \(error, privacy: .private)")
            return false
        }
    }

    /// Uploads a new avatar and mirrors the updated user into the open chat list.
    @discardableResult
    func updateAvatar(data: Data, contentType: String, thumbhash: String? = nil) async -> User? {
        do {
            let user = try await backend.uploadAvatar(
                data: data,
                contentType: contentType,
                thumbhash: thumbhash
            )
            currentUser = user
            mirrorUser(user)
            return user
        } catch {
            Logger.bloom.error("avatar upload failed: \(error, privacy: .private)")
            return nil
        }
    }

    /// Deletes the avatar on the server and mirrors the updated user into the open chat list.
    @discardableResult
    func deleteAvatar() async -> User? {
        do {
            let user = try await backend.deleteAvatar()
            currentUser = user
            mirrorUser(user)
            return user
        } catch {
            Logger.bloom.error("avatar delete failed: \(error, privacy: .private)")
            return nil
        }
    }

    private func mirrorUser(_ user: User) {
        conversations = conversations.map { chat in
            var chat = chat
            if chat.me?.id == user.id {
                chat.me = user
            }
            if chat.recipient?.id == user.id {
                chat.recipient = user
            }
            return chat
        }
    }
}
