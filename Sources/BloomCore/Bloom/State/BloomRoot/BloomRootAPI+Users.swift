import Foundation

extension BloomRootAPI {
    func user(id: String) async throws -> User {
        try await client.getOrFetchUser(id: id)
    }

    func freshUser(id: String) async throws -> User {
        try await client.getUser(id: id)
    }

    func editUser(_ request: EditRequest) async throws -> User {
        try await client.editUser(request).user
    }

    func uploadAvatar(data: Data, contentType: String) async throws -> User {
        try await client.uploadAvatar(data: data, contentType: contentType)
    }

    func uploadAvatar(data: Data, contentType: String, thumbhash: String?) async throws -> User {
        try await client.uploadAvatar(data: data, contentType: contentType, thumbhash: thumbhash)
    }

    func deleteAvatar() async throws -> User {
        try await client.deleteAvatar()
    }

    func userByUsername(_ username: String) async throws -> User {
        try await client.getUserByUsername(username: username)
    }
}
