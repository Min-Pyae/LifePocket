//
//  FocusTimerCoordinator.swift
//  LifePocket
//

import ActivityKit
import Foundation
import Observation
import SwiftData
import UIKit
import UserNotifications

/// Owns the app's focus timer and keeps its saved state, Live Activity, and end notification in sync.
@Observable
final class FocusTimerCoordinator {
    let engine = PomodoroEngine()
    /// Set when the user opens the app from the timer's notification.
    var wantsFocusTab = false

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var syncTask: Task<Void, Never>?
    @ObservationIgnored private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    @ObservationIgnored private let notificationDelegate = FocusNotificationDelegate()

    private static let storageKey = "lp.focus.snapshot"
    fileprivate static let notificationID = "lp.focus.finished"
    /// Follow-up reminders scheduled by earlier builds, cleared so none of them still fire.
    private static let legacyReminderIDs = (0..<48).map { "lp.focus.finished.pulse.\($0)" }

    static func workEndNotificationIdentifiers() -> [String] {
        [notificationID] + legacyReminderIDs
    }

    func cancelWorkEndAlertNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.workEndNotificationIdentifiers())
        center.removeDeliveredNotifications(withIdentifiers: Self.workEndNotificationIdentifiers())
    }

    init(context: ModelContext) {
        self.context = context
        PreferencesStore.applyFocusSettings(to: engine)

        notificationDelegate.onOpen = { [weak self] in
            self?.wantsFocusTab = true
            self?.engine.refresh()
        }
        UNUserNotificationCenter.current().delegate = notificationDelegate
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: Self.legacyReminderIDs)

        engine.onSessionFinished = { [weak self] phase, minutes, endedAt in
            self?.record(phase: phase, minutes: minutes, endedAt: endedAt)
        }

        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let snapshot = try? JSONDecoder().decode(PomodoroEngine.Snapshot.self, from: data) {
            engine.restore(snapshot)
        }

        engine.onStateChange = { [weak self] in self?.sync() }
        sync()
    }

    func sceneDidBecomeActive() {
        endBackgroundTask()
        engine.refresh()
        cancelWorkEndAlertNotifications()
        sync()
    }

    func sceneDidEnterBackground() {
        sync()
        beginBackgroundTaskIfNeeded()
    }

    private func beginBackgroundTaskIfNeeded() {
        let needsTask = engine.isRunning || engine.pendingWorkCompletion != nil
        guard needsTask, backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "FocusTimer") { [weak self] in
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    private func record(phase: FocusPhaseKind, minutes: Int, endedAt: Date) {
        if phase == .work {
            let session = FocusSession(phase: phase, plannedMinutes: minutes, startedAt: endedAt)
            session.completed = true
            session.endedAt = endedAt
            context.insert(session)
            try? context.save()

            if UIApplication.shared.applicationState != .active {
                LPFocusAlarmSound.startAlarmLoop()
                beginBackgroundTaskIfNeeded()
            }
        }

        if phase != .work,
           UIApplication.shared.applicationState == .active,
           Date().timeIntervalSince(endedAt) < 2 {
            LPHaptics.timerEnded()
        }
    }

    private func sync() {
        let snapshot = engine.snapshot
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }

        let state = activityState()
        let isForeground = UIApplication.shared.applicationState != .background

        // Serialize updates so rapid taps can't leave things out of order.
        let previous = syncTask
        let pendingWorkEnd = engine.pendingWorkCompletion != nil
        syncTask = Task { [weak self] in
            await previous?.value
            await Self.updateActivity(state)
            await Self.updateNotifications(
                state: state,
                pendingWorkEnd: pendingWorkEnd,
                isForeground: isForeground
            )
            if pendingWorkEnd {
                LPFocusAlarmSound.startAlarmLoop()
                self?.beginBackgroundTaskIfNeeded()
            } else if !pendingWorkEnd {
                LPFocusAlarmSound.stopAlarmLoop()
            }
            if (state?.isPaused ?? true) && !pendingWorkEnd { self?.endBackgroundTask() }
        }
    }

    private func activityState() -> FocusActivityAttributes.ContentState? {
        guard engine.hasStarted else { return nil }
        let total = TimeInterval(engine.totalSeconds)
        if let end = engine.endDate {
            return .init(phase: engine.phase.rawValue, startDate: end.addingTimeInterval(-total), endDate: end, pausedRemaining: nil)
        }
        let end = Date().addingTimeInterval(TimeInterval(engine.secondsRemaining))
        return .init(phase: engine.phase.rawValue, startDate: end.addingTimeInterval(-total), endDate: end, pausedRemaining: engine.secondsRemaining)
    }

    private static func updateActivity(_ state: FocusActivityAttributes.ContentState?) async {
        let activities = Activity<FocusActivityAttributes>.activities
        guard let state else {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            return
        }

        let content = ActivityContent(state: state, staleDate: state.isPaused ? nil : state.endDate)
        let live = activities.filter { $0.activityState == .active || $0.activityState == .stale }
        if let current = live.first {
            if current.content.state != state { await current.update(content) }
            for extra in live.dropFirst() {
                await extra.end(nil, dismissalPolicy: .immediate)
            }
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            _ = try? Activity.request(attributes: FocusActivityAttributes(), content: content, pushType: nil)
        }
    }

    private static func updateNotifications(
        state: FocusActivityAttributes.ContentState?,
        pendingWorkEnd: Bool,
        isForeground: Bool
    ) async {
        let center = UNUserNotificationCenter.current()

        // In the background a just-finished session must keep its notification, since that is the alert.
        if isForeground || state != nil {
            center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        }

        guard !pendingWorkEnd, let state, !state.isPaused else { return }
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return }

        let delay = state.endDate.timeIntervalSinceNow
        guard delay > 0 else { return }

        let content = UNMutableNotificationContent()
        if state.phase == FocusPhaseKind.work.rawValue {
            content.title = "Focus session complete"
            content.body = "Open Life Pocket to start your break."
            content.sound = LPFocusAlarmSound.notificationSound
        } else {
            content.title = "Break is over"
            content.body = "Ready for your next focus session?"
            content.sound = .default
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delay), repeats: false)
        try? await center.add(UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger))
    }
}

// Uses the completion-handler callbacks on purpose. The `async` versions can finish off the main
// thread, which makes UIKit abort when the user taps a notification.
private nonisolated final class FocusNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    @MainActor var onOpen: (() -> Void)?

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if notification.request.identifier.hasPrefix("lp.focus.finished") {
            DispatchQueue.main.async {
                MainActor.assumeIsolated { LPFocusAlarmSound.startAlarmLoop() }
                completionHandler([.sound, .banner])
            }
            return
        }
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.onOpen?() }
            completionHandler()
        }
    }
}
