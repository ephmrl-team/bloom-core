//
//  BloomRootEventQueueTests.swift
//  Bloom
//

@testable import BloomCore
import Foundation
import Testing

@Suite("BloomRoot event queue")
struct BloomRootEventQueueTests {
    private actor Recorder {
        private var values: [Int] = []

        func append(_ value: Int) {
            values.append(value)
        }

        func snapshot() -> [Int] {
            values
        }
    }

    @Test("Delivers callbacks in enqueue order even when the first is slower")
    func preservesOrder() async {
        let queue = BloomRootEventQueue()
        let recorder = Recorder()

        queue.enqueue {
            try? await Task.sleep(for: .milliseconds(50))
            await recorder.append(1)
        }
        queue.enqueue {
            await recorder.append(2)
        }

        var values: [Int] = []
        for _ in 0 ..< 200 {
            values = await recorder.snapshot()
            if values.count == 2 {
                break
            }
            try? await Task.sleep(for: .milliseconds(5))
        }

        #expect(values == [1, 2])
    }
}
