//
//  WatchSession.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Observation
import WatchConnectivity
import WidgetKit

/// The watch's side of the connection to the iPhone, and what the screens show.
/// - Today's numbers come from the phone (application context, complication transfers, replies).
/// - A log from the watch shows right away and goes to the phone, which writes it and sends its
///   new numbers back. With the phone out of reach, the system queues it until the phone is back.
@MainActor
@Observable
final class WatchSession: NSObject {

    static let shared = WatchSession()

    /// `-screenshots`: a demo day and no phone.
    static let isDemo = ProcessInfo.processInfo.arguments.contains("-screenshots")

    private(set) var state: WatchAppDayState
    private(set) var today: SimpleDate = .today

    /// What to show, or nil until the phone has sent a day.
    var day: WatchAppDay? { state.display(on: today) }

    private let store = WatchAppDayStore()

    private override init() {
        if Self.isDemo {
            var demo = WatchAppDayState()
            _ = demo.receive(.demo())
            state = demo
        } else {
            state = store.load()
        }
        super.init()
    }

    func activate() {
        guard !Self.isDemo, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.delegate == nil else { return }
        session.delegate = self
        session.activate()
    }

    /// A new day, or back on screen: show the right day's numbers.
    func refreshToday() {
        today = .today
    }

    func log(_ action: WatchAppRequest.Action) {
        let request = WatchAppRequest(day: .today, action: action)
        state.add(request)
        save()
        guard !Self.isDemo else { return }
        send(request)
    }

    /// Lets a background refresh finish taking what the phone sent.
    func finishBackgroundTransfers() async {
        activate()
        for _ in 0..<50 where WCSession.default.activationState != .activated || WCSession.default.hasContentPending {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    // MARK: - Sending

    private func send(_ request: WatchAppRequest) {
        let session = WCSession.default
        // Not connected yet: it stays pending and goes once the session is up.
        guard session.activationState == .activated else { return }
        let payload = request.dictionary()
        guard session.isReachable else {
            session.transferUserInfo(payload)
            return
        }
        session.sendMessage(payload, replyHandler: { reply in
            let day = WatchAppDay.from(reply)
            Task { @MainActor in
                if let day { self.receive(day) }
            }
        }, errorHandler: { _ in
            // The phone logs a request once, so queueing it after a failed message is safe.
            session.transferUserInfo(payload)
        })
    }

    /// Sends again whatever the phone hasn't confirmed, e.g. a log made before the session was up.
    /// The phone logs each request once.
    private func resendPending() {
        let session = WCSession.default
        let queued = Set(session.outstandingUserInfoTransfers.compactMap { WatchAppRequest.from($0.userInfo)?.id })
        for request in state.pendingRequests where !queued.contains(request.id) {
            session.transferUserInfo(request.dictionary())
        }
    }

    // MARK: - Receiving

    private func receive(_ day: WatchAppDay) {
        guard state.receive(day) else { return }
        today = .today
        save()
    }

    private func save() {
        guard !Self.isDemo else { return }
        store.save(state)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

extension WatchSession: WCSessionDelegate {

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        let day = WatchAppDay.from(session.receivedApplicationContext)
        Task { @MainActor in
            if let day { self.receive(day) }
            self.resendPending()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let day = WatchAppDay.from(applicationContext) else { return }
        Task { @MainActor in self.receive(day) }
    }

    /// The phone's complication updates (`transferCurrentComplicationUserInfo`) arrive here.
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let day = WatchAppDay.from(userInfo) else { return }
        Task { @MainActor in self.receive(day) }
    }
}
