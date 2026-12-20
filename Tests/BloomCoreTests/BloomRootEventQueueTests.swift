//
//  BloomRootEventQueueTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("BloomRoot event queue")
struct BloomRootEventQueueTests {
    @MainActor
    private final class Recorder {
        private(set) var values: [Int] = []

        func append(_ value: Int) {
            values.append(value)
        }
    }

    @MainActor
    private final class Gate {
        private var continuation: CheckedContinuation<Void, Never>?
        private var isOpen = false

        var isWaiting: Bool {
            continuation != nil
        }

        func wait() async {
            if isOpen {
                return
            }
            await withCheckedContinuation { continuation = $0 }
        }

        func open() {
            isOpen = true
            continuation?.resume()
            continuation = nil
        }
    }

    @Test("Delivers callbacks in enqueue order even when the first is slower")
    func preservesOrder() async {
        let queue = BloomRootEventQueue()
        let recorder = Recorder()
        let gate = Gate()

        queue.enqueue {
            await gate.wait()
            await recorder.append(1)
        }
        queue.enqueue {
            await recorder.append(2)
        }

        #expect(await eventually { gate.isWaiting })
        gate.open()
        #expect(await eventually { recorder.values == [1, 2] })
    }
}
