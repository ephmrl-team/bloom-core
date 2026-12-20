import Foundation

public enum BloomRootError: LocalizedError {
    case missingStorage
    case clientUnavailable
    case databaseKeyUnavailable
    case missingPayload
    case databaseSchemaMismatch(Error)
    case initializationFailed(Error)

    /// The SDK reports SQLite problems as plain text: a database from an older build fails
    /// while creating the schema instead of opening. Callers surface it instead of wiping data.
    public nonisolated static func isDatabaseFailure(_ error: Error) -> Bool {
        let text = error.localizedDescription.lowercased()
        let transient = ["locked", "busy", "full", "readonly", "read-only", "disk i/o", "unable to open"]
        if transient.contains(where: text.contains) {
            return false
        }
        return text.contains("no such table") || text.contains("no such column") || text.contains("schema")
    }

    public var errorDescription: String? {
        switch self {
        case .missingStorage:
            return "App storage is not available."
        case .clientUnavailable:
            return "Failed to create the bloom root client."
        case .databaseKeyUnavailable:
            return "Failed to load the local database key."
        case .missingPayload:
            return "bloom root returned an empty payload."
        case .databaseSchemaMismatch:
            return "The local database schema is incompatible with this version of the app."
        case let .initializationFailed(error):
            return "Failed to initialize bloom root: \(error.localizedDescription)"
        }
    }
}
