//
//  BloomRootEventQueue.swift
//  Bloom
//

import Foundation

/// Serializes listener callbacks so decode and delivery keep the order the client emitted them in.
final nonisolated class BloomRootEventQueue: @unchecked Sendable {
    private let lock = NSLock()
    private var tail: Task<Void, Never>?

    func enqueue(_ operation: @escaping @Sendable () async -> Void) {
        lock.lock()
        let previous = tail
        let next = Task {
            await previous?.value
            await operation()
        }
        tail = next
        lock.unlock()
    }
}
