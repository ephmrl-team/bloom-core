//
//  FingerprintTrustStore.swift
//  Bloom
//

import Foundation
import Observation
import OSLog

protocol FingerprintTrustStorage {
    func load() -> [String: String]
    func save(_ records: [String: String]) throws
    func clear()
}

/// Device-only Keychain storage for trust records.
struct KeychainFingerprintTrustStorage: FingerprintTrustStorage {
    private let service = "pw.bloomapp.auth"
    private let account = "fingerprint_trust"

    func load() -> [String: String] {
        guard let value = KeychainHelper.shared.read(service: service, account: account),
              let data = value.data(using: .utf8) else { return [:] }
        do {
            return try JSONDecoder().decode([String: String].self, from: data)
        } catch {
            Logger.bloom.error("fingerprint trust decode failed: \(error, privacy: .private)")
            return [:]
        }
    }

    func save(_ records: [String: String]) throws {
        let data = try JSONEncoder().encode(records)
        guard let value = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidValue
        }
        try KeychainHelper.shared.save(value, service: service, account: account)
    }

    func clear() {
        KeychainHelper.shared.delete(service: service, account: account)
    }
}

struct UserDefaultsFingerprintTrustStorage: FingerprintTrustStorage {
    let defaults: UserDefaults
    private let key = "fingerprintTrust"

    func load() -> [String: String] {
        defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    func save(_ records: [String: String]) {
        defaults.set(records, forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}

/// Trust-on-first-use records for fingerprints the user confirmed. Only public hashes are stored.
@Observable
public final class FingerprintTrustStore {
    public enum Status: Equatable {
        case unverified
        case verified
        case changed
    }

    public static let shared = FingerprintTrustStore()

    private let storage: any FingerprintTrustStorage
    private var revision = 0

    public convenience init() {
        self.init(storage: KeychainFingerprintTrustStorage())
    }

    public convenience init(defaults: UserDefaults) {
        self.init(storage: UserDefaultsFingerprintTrustStorage(defaults: defaults))
    }

    init(storage: any FingerprintTrustStorage) {
        self.storage = storage
    }

    public func status(for userID: String, currentHex: String) -> Status {
        _ = revision
        guard let stored = records[userID], !currentHex.isEmpty else { return .unverified }
        return stored == currentHex ? .verified : .changed
    }

    public func markVerified(userID: String, hex: String) {
        guard !userID.isEmpty, !hex.isEmpty else { return }
        var next = records
        next[userID] = hex
        save(next)
    }

    public func reset(userID: String) {
        var next = records
        guard next.removeValue(forKey: userID) != nil else { return }
        save(next)
    }

    public func clearAll() {
        storage.clear()
        revision += 1
    }

    private var records: [String: String] {
        storage.load()
    }

    private func save(_ records: [String: String]) {
        do {
            try storage.save(records)
            revision += 1
        } catch {
            Logger.bloom.error("fingerprint trust save failed: \(error, privacy: .private)")
        }
    }
}
