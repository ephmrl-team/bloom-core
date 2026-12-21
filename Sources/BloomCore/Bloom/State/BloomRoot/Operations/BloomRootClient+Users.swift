@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getMe() async throws -> User {
        let data = try await run { client, token in
            try client.getMe(token)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getOrFetchMe() async throws -> User {
        let data = try await run { client, token in
            try client.getOrFetchMe(token)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getUser(id: String) async throws -> User {
        let data = try await run { client, token in
            try client.getUser(token, userID: id)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getOrFetchUser(id: String) async throws -> User {
        let data = try await run { client, token in
            try client.getOrFetchUser(token, userID: id)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func editUser(_ request: EditRequest) async throws -> EditUserResponse {
        let data = try await run { client, token in
            let sdkRequest = ClientEditRequest()
            sdkRequest.username = request.username
            sdkRequest.hasUsername = request.hasUsername
            sdkRequest.displayName = request.displayName
            sdkRequest.hasDisplayName = request.hasDisplayName
            sdkRequest.description = request.description
            sdkRequest.hasDescription = request.hasDescription
            return try client.editUser(token, req: sdkRequest)
        }
        let user = try await BloomRootJSON.decode(User.self, from: data)
        return EditUserResponse(success: true, user: user)
    }

    func getUserByUsername(username: String) async throws -> User {
        let data = try await run { client, token in
            try client.getUserByUsername(token, username: username)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func uploadAvatar(data: Data, contentType: String) async throws -> User {
        try await uploadAvatar(data: data, contentType: contentType, thumbhash: nil)
    }

    func uploadAvatar(data: Data, contentType: String, thumbhash: String?) async throws -> User {
        let userJSON = try await run { client, token in
            if let thumbhash, !thumbhash.isEmpty {
                return try client.uploadAvatar(
                    withThumbhash: token,
                    data: data,
                    contentType: contentType,
                    thumbhash: thumbhash
                )
            }
            return try client.uploadAvatar(token, data: data, contentType: contentType)
        }
        return try await BloomRootJSON.decode(User.self, from: userJSON)
    }

    func deleteAvatar() async throws -> User {
        let userJSON = try await run { client, token in
            try client.deleteAvatar(token)
        }
        return try await BloomRootJSON.decode(User.self, from: userJSON)
    }

    func searchUsers(query: String) async throws -> [User] {
        let data = try await run { client, token in
            try client.searchUsers(token, query: query)
        }
        return try await BloomRootJSON.decode([User].self, from: data)
    }

    func registerUserListener(_ listener: ClientUserListenerProtocol?) {
        client.register(listener)
    }

    func unregisterUserListener() {
        client.unregisterUserListener()
    }
}
