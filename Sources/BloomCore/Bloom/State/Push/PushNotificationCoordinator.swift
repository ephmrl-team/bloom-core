import Foundation

public extension Notification.Name {
    static let pushTokenDidChange = Notification.Name("BloomPushTokenDidChange")
    static let openChatFromPush = Notification.Name("BloomOpenChatFromPush")
}

@MainActor
public final class PushNotificationCoordinator {
    public static let shared = PushNotificationCoordinator()

    public private(set) var deviceToken: String?
    private var pendingChatID: Int?

    public var environment: String {
        #if DEBUG
            "sandbox"
        #else
            "production"
        #endif
    }

    public func updateDeviceToken(_ token: String) {
        deviceToken = token
        NotificationCenter.default.post(name: .pushTokenDidChange, object: nil)
    }

    public func setPendingChatID(_ chatID: Int) {
        pendingChatID = chatID
        NotificationCenter.default.post(name: .openChatFromPush, object: nil)
    }

    public func consumePendingChatID() -> Int? {
        defer { pendingChatID = nil }
        return pendingChatID
    }
}
