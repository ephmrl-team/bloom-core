@preconcurrency import BloomRoot
import Foundation
import OSLog

@MainActor
final class BloomRootClient {
    /// The BloomRoot release bundled with this build, as reported by the framework.
    static var version: String {
        ClientVersion()
    }

    private(set) var client: ClientBloomClient
    private var isInitialized = false

    init(configuration: BloomRootConfiguration) throws {
        guard let client = ClientNewClient(
            configuration.baseURL,
            configuration.websocketURL,
            configuration.storagePath,
            configuration.encryptionKey
        ) else {
            throw BloomRootError.clientUnavailable
        }
        self.client = client
    }

    func initialize() async throws {
        guard !isInitialized else { return }

        do {
            try await run { client, _ in try client.initialize() }
        } catch {
            guard BloomRootError.isDatabaseFailure(error) else {
                throw BloomRootError.initializationFailed(error)
            }
            throw BloomRootError.databaseSchemaMismatch(error)
        }

        isInitialized = true
    }

    func freeMemory() {
        client.freeMemory()
    }

    var logFilePath: String {
        client.logFilePath()
    }

    func run<T: Sendable>(
        _ operation: @escaping @Sendable (ClientBloomClient, ClientCancelToken?) throws -> T
    ) async throws -> T {
        let client = client
        let token = CancelTokenHandle(token: ClientNewCancelToken())
        return try await withTaskCancellationHandler {
            try await Task.detached(priority: .userInitiated) { @Sendable in
                try operation(client, token.token)
            }.value
        } onCancel: {
            token.cancel()
        }
    }
}

private nonisolated struct CancelTokenHandle: @unchecked Sendable {
    let token: ClientCancelToken?

    func cancel() {
        token?.cancel()
    }
}
