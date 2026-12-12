//
//  RunOnceTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Testing

@MainActor
struct RunOnceTests {

    private actor Counter {
        private(set) var value = 0
        func increment() { value += 1 }
    }

    @Test func theWorkRunsOnceHoweverManyCallersAsk() async {
        let counter = Counter()
        let once = RunOnce { await counter.increment() }
        #expect(!once.isDone)

        async let first: Void = once.run()
        async let second: Void = once.run()
        _ = await (first, second)
        await once.run()

        #expect(await counter.value == 1)
        #expect(once.isDone)
    }

    /// The crash in 4.8 build 107: the watch connection used the app's services before the setup
    /// screen had finished registering them. A second caller has to wait for the work, not skip it.
    @Test func aCallerArrivingWhileTheWorkRunsWaitsForIt() async {
        let counter = Counter()
        let once = RunOnce {
            try? await Task.sleep(for: .milliseconds(50))
            await counter.increment()
        }

        async let first: Void = once.run()
        await Task.yield()
        await once.run()

        #expect(await counter.value == 1)
        #expect(once.isDone)
        await first
    }
}
