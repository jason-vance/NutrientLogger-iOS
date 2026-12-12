//
//  RunOnce.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// Runs some async work once, however many callers ask for it, and lets each of them wait for it to
/// finish. The app's setup uses it: the setup screen and the Apple Watch connection can each be the
/// first to need it.
@MainActor
final class RunOnce {

    private let work: @Sendable () async -> Void
    private var task: Task<Void, Never>?

    /// True once the work has finished.
    private(set) var isDone = false

    init(_ work: @escaping @Sendable () async -> Void) {
        self.work = work
    }

    /// Starts the work if nobody has yet, and waits for it to finish.
    func run() async {
        if task == nil {
            let work = self.work
            task = Task { await work() }
        }
        await task?.value
        isDone = true
    }
}
