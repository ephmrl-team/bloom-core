//
//  NetworkMonitor.swift
//  Bloom
//

import Foundation
import Network
import Observation

#if os(iOS)
    @preconcurrency import CoreTelephony
#endif

/// Reports whether the device has a network path the app can use and when it changes.
@Observable
@MainActor
public final class NetworkMonitor {
    public private(set) var isOnline = true
    public private(set) var networkChangeCount = 0

    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var lastPathSignature: PathSignature?
    @ObservationIgnored private var isCellularPath = false
    #if os(iOS)
        @ObservationIgnored private let telephonyInfo = CTTelephonyNetworkInfo()
        @ObservationIgnored private var lastRadioTechnology: String?
        @ObservationIgnored nonisolated(unsafe) private var radioObserver: NSObjectProtocol?
    #endif

    public init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let signature = PathSignature(path: path)
            // The monitor calls back on the queue it was started with, which is the main one.
            MainActor.assumeIsolated {
                self?.handlePathUpdate(signature)
            }
        }
        monitor.start(queue: .main)

        #if os(iOS)
            startRadioObservation()
        #endif
    }

    nonisolated deinit {
        monitor.cancel()
        #if os(iOS)
            if let radioObserver {
                NotificationCenter.default.removeObserver(radioObserver)
            }
        #endif
    }

    private func handlePathUpdate(_ signature: PathSignature) {
        isOnline = signature.isSatisfied
        isCellularPath = signature.isSatisfied
            && signature.hasCellular
            && !signature.hasWifi
            && !signature.hasWiredEthernet

        guard let previous = lastPathSignature else {
            lastPathSignature = signature
            return
        }
        guard signature != previous else { return }
        lastPathSignature = signature

        if signature.isSatisfied {
            networkChangeCount &+= 1
        }
    }

    #if os(iOS)
        private func startRadioObservation() {
            refreshRadioTechnology()
            radioObserver = NotificationCenter.default.addObserver(
                forName: .CTServiceRadioAccessTechnologyDidChange,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshRadioTechnology()
                }
            }
        }

        private func refreshRadioTechnology() {
            let technologies = telephonyInfo.serviceCurrentRadioAccessTechnology
            let active = telephonyInfo.dataServiceIdentifier.flatMap { technologies?[$0] }
            guard let technology = active ?? technologies?.values.first else { return }

            if let lastRadioTechnology, lastRadioTechnology != technology, isCellularPath {
                networkChangeCount &+= 1
            }
            lastRadioTechnology = technology
        }
    #endif

    private nonisolated struct PathSignature: Equatable, Sendable {
        let isSatisfied: Bool
        let isExpensive: Bool
        let isConstrained: Bool
        let hasWifi: Bool
        let hasCellular: Bool
        let hasWiredEthernet: Bool
        let hasOther: Bool

        init(path: NWPath) {
            isSatisfied = path.status == .satisfied
            isExpensive = path.isExpensive
            isConstrained = path.isConstrained
            hasWifi = path.usesInterfaceType(.wifi)
            hasCellular = path.usesInterfaceType(.cellular)
            hasWiredEthernet = path.usesInterfaceType(.wiredEthernet)
            hasOther = path.usesInterfaceType(.other)
        }
    }
}
