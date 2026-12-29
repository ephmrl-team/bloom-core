@preconcurrency import BloomRoot
import Foundation

extension BloomRootClient {
    func getMe() async throws -> User {
        try await run { client, token in
            let data = try client.getMe(token)
            return try BloomRootProtoDecoder.decodeUser(data)
        }
    }

    func getOrFetchMe() async throws -> User {
        try await run { client, token in
            let data = try client.getOrFetchMe(token)
            return try BloomRootProtoDecoder.decodeUser(data)
        }
    }

    func getUser(id: String) async throws -> User {
        try await run { client, token in
            let data = try client.getUser(token, userID: id)
            return try BloomRootProtoDecoder.decodeUser(data)
        }
    }

    func getOrFetchUser(id: String) async throws -> User {
        try await run { client, token in
            let data = try client.getOrFetchUser(token, userID: id)
            return try BloomRootProtoDecoder.decodeUser(data)
        }
    }

    func editUser(_ request: EditRequest) async throws -> EditUserResponse {
        try await run { client, token in
            let sdkRequest = MobileEditRequest()
            sdkRequest.username = request.username
            sdkRequest.hasUsername = request.hasUsername
            sdkRequest.displayName = request.displayName
            sdkRequest.hasDisplayName = request.hasDisplayName
            sdkRequest.description = request.description
            sdkRequest.hasDescription = request.hasDescription
            let data = try client.editUser(token, req: sdkRequest)
            let user = try BloomRootProtoDecoder.decodeUser(data)
            return EditUserResponse(success: true, user: user)
        }
    }

    func getUserByUsername(username: String) async throws -> User {
        try await run { client, token in
            let data = try client.getUserByUsername(token, username: username)
            return try BloomRootProtoDecoder.decodeUser(data)
        }
    }

    func uploadAvatar(data: Data, contentType: String) async throws -> User {
        try await uploadAvatar(data: data, contentType: contentType, thumbhash: nil)
    }

    func uploadAvatar(data: Data, contentType: String, thumbhash: String?) async throws -> User {
        try await run { client, token in
            let userProto: Data
            if let thumbhash, !thumbhash.isEmpty {
                userProto = try client.uploadAvatar(
                    withThumbhash: token,
                    data: data,
                    contentType: contentType,
                    thumbhash: thumbhash
                )
            } else {
                userProto = try client.uploadAvatar(token, data: data, contentType: contentType)
            }
            return try BloomRootProtoDecoder.decodeUser(userProto)
        }
    }

    func deleteAvatar() async throws -> User {
        try await run { client, token in
            let userProto = try client.deleteAvatar(token)
            return try BloomRootProtoDecoder.decodeUser(userProto)
        }
    }

    func searchUsers(query: String) async throws -> [User] {
        try await run { client, token in
            let data = try client.searchUsers(token, query: query)
            return try BloomRootProtoDecoder.decodeUserList(data)
        }
    }

    func registerUserListener(_ listener: (any MobileUserListenerProtocol)?) {
        client.register(listener)
    }

    func unregisterUserListener() {
        client.unregisterUserListener()
    }
}
