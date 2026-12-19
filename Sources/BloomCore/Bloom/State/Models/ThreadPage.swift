//
//  ThreadPage.swift
//  Bloom
//

import CoreGraphics
import Foundation

/// One page of a thread, so the SDK's five-argument call stays behind a single value.
public nonisolated struct ThreadPage: Sendable {
    public let chatID: Int
    public let messageID: Int
    public var beforeID: Int = 0
    public var afterID: Int = 0
    public var count: Int = 100
}
