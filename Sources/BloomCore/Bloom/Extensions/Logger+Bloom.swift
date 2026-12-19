//
//  Logger+Bloom.swift
//  Bloom
//

import Foundation
import OSLog

public extension Logger {
    nonisolated static let bloom = Logger(subsystem: "pw.ephmrl.bloom", category: "app")
}
