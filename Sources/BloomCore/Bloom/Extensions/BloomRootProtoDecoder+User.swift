import Foundation

nonisolated extension BloomRootProtoDecoder {
    static func decodeUser(_ data: Data) throws -> User {
        var reader = BloomRootProtoReader(data)
        return try decodeUser(&reader)
    }

    static func decodeUser(_ reader: inout BloomRootProtoReader) throws -> User {
        var id = ""
        var username = ""
        var displayName: String?
        var description: String?
        var avatar: String?
        var avatarThumbhash: String?
        var mlKem768PublicKey = ""
        var x448PublicKey = ""
        var ed448PublicKey = ""
        var date = Date.distantPast
        var isBlocked = false

        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): id = try reader.readString()
            case (2, 2): username = try reader.readString()
            case (3, 2): displayName = try reader.readString()
            case (4, 2): description = try reader.readString()
            case (5, 2): avatar = try reader.readString()
            case (6, 2): avatarThumbhash = try reader.readString()
            case (7, 2): mlKem768PublicKey = try reader.readString()
            case (8, 2): x448PublicKey = try reader.readString()
            case (9, 2): ed448PublicKey = try reader.readString()
            case (10, 2):
                var sub = try reader.readMessage()
                date = try timestamp(&sub)
            case (11, 0): isBlocked = try reader.readBool()
            default: try reader.skipField(field)
            }
        }

        return User(
            id: id,
            username: username,
            displayName: displayName,
            description: description,
            avatar: avatar,
            avatarThumbhash: avatarThumbhash,
            mlKem768PublicKey: mlKem768PublicKey,
            x448PublicKey: x448PublicKey,
            ed448PublicKey: ed448PublicKey,
            date: date,
            isBlocked: isBlocked
        )
    }

    static func decodeUserList(_ data: Data) throws -> [User] {
        var reader = BloomRootProtoReader(data)
        var users: [User] = []
        while let field = try reader.nextField() {
            guard field.number == 1, field.wireType == 2 else {
                try reader.skipField(field)
                continue
            }
            var sub = try reader.readMessage()
            users.append(try decodeUser(&sub))
        }
        return users
    }

    static func decodeUserBlockState(_ data: Data) throws -> UserBlockState {
        var reader = BloomRootProtoReader(data)
        var userID = ""
        var isBlocked = false
        while let field = try reader.nextField() {
            switch (field.number, field.wireType) {
            case (1, 2): userID = try reader.readString()
            case (2, 0): isBlocked = try reader.readBool()
            default: try reader.skipField(field)
            }
        }
        return UserBlockState(userID: userID, isBlocked: isBlocked)
    }
}
