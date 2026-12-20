@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getMe() async throws -> User {
        let data = try await run { client in
            try client.getMe(nil)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getOrFetchMe() async throws -> User {
        let data = try await run { client in
            try client.getOrFetchMe(nil)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getUser(id: String) async throws -> User {
        let data = try await run { client in
            try client.getUser(nil, userID: id)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func getOrFetchUser(id: String) async throws -> User {
        let data = try await run { client in
            try client.getOrFetchUser(nil, userID: id)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func editUser(_ request: EditRequest) async throws -> EditUserResponse {
        let data = try await run { client in
            let sdkRequest = ClientEditRequest()
            sdkRequest.username = request.username
            sdkRequest.hasUsername = request.hasUsername
            sdkRequest.displayName = request.displayName
            sdkRequest.hasDisplayName = request.hasDisplayName
            sdkRequest.description = request.description
            sdkRequest.hasDescription = request.hasDescription
            return try client.editUser(nil, req: sdkRequest)
        }
        let user = try await BloomRootJSON.decode(User.self, from: data)
        return EditUserResponse(success: true, user: user)
    }

    func getUserByUsername(username: String) async throws -> User {
        let data = try await run { client in
            try client.getUserByUsername(nil, username: username)
        }
        return try await BloomRootJSON.decode(User.self, from: data)
    }

    func uploadAvatar(data: Data, contentType: String) async throws -> User {
        let userJSON = try await run { client in
            try client.uploadAvatar(nil, data: data, contentType: contentType)
        }
        return try await BloomRootJSON.decode(User.self, from: userJSON)
    }

    func searchUsers(query: String) async throws -> [User] {
        let data = try await run { client in
            try client.searchUsers(nil, query: query)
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
