//
//  StorageBucket.swift
//  Bloom
//

/// The local storage buckets measured and cleared by `StorageUsageReader`.
public nonisolated enum StorageBucket: Hashable, Sendable {
    case chats
    case documents
    case media
    case cache
    case photos
    case videos
    case caches
    case httpStorages
    case splashBoard
}
