//
//  SeededGenerator.swift
//  Bloom
//

import Foundation

/// SplitMix64 generator so randomized state-machine tests replay identically.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    mutating func bool(probability: Double = 0.5) -> Bool {
        Double.random(in: 0 ..< 1, using: &self) < probability
    }
}
