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

    let meditation = MeditationEngine()
    var wantsMeditation = false

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var syncTask: Task<Void, Never>?
    @ObservationIgnored private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    @ObservationIgnored private let notificationDelegate = FocusNotificationDelegate()

    private static let storageKey = "lp.focus.snapshot"
    fileprivate nonisolated static let notificationID = "lp.focus.finished"
    private static let meditationStorageKey = "lp.mental.snapshot"
    fileprivate nonisolated static let meditationNotificationID = "lp.mental.finished"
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

        notificationDelegate.onOpen = { [weak self] id in
            if id == Self.meditationNotificationID {
                self?.wantsMeditation = true
                self?.meditation.refresh()
            } else {
                self?.wantsFocusTab = true
                self?.engine.refresh()
            }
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

        let savedMinutes = UserDefaults.standard.integer(forKey: PreferencesStorageKey.meditationMinutes)
        meditation.configure(minutes: savedMinutes > 0 ? savedMinutes : 10)
        meditation.onSessionCompleted = { [weak self] minutes, startedAt, endedAt in
            self?.recordMeditation(minutes: minutes, startedAt: startedAt, endedAt: endedAt)
        }
        if let data = UserDefaults.standard.data(forKey: Self.meditationStorageKey),
           let snapshot = try? JSONDecoder().decode(MeditationEngine.Snapshot.self, from: data) {
            meditation.restore(snapshot)
        }
        meditation.onStateChange = { [weak self] in self?.sync() }
        sync()
    }

    func sceneDidBecomeActive() {
        endBackgroundTask()
        engine.refresh()
        meditation.refresh()
        cancelWorkEndAlertNotifications()
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [Self.meditationNotificationID])
        sync()
        LPFocusAlarmSound.limitBackgroundRinging()

        // Leaving while the alarm rings: post a notification so iOS vibrates as well.
        guard LPFocusAlarmSound.isLooping, LPFocusAlarmSound.vibrationOnlyNotificationSound != nil else { return }
        if engine.pendingWorkCompletion != nil {
            postRingingNotification(phase: FocusPhaseKind.work.rawValue, id: Self.notificationID)
        } else if meditation.pendingCompletion != nil {
            postRingingNotification(phase: FocusActivityAttributes.meditationPhase, id: Self.meditationNotificationID)
        }
    }

    func sceneDidEnterBackground() {
        sync()
        LPFocusAlarmSound.limitBackgroundRinging()
        beginBackgroundTaskIfNeeded()
    }

    private func beginBackgroundTaskIfNeeded() {
        let needsTask = engine.isRunning || meditation.isRunning || hasPendingEnd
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

    private var hasPendingEnd: Bool {
        engine.pendingWorkCompletion != nil || meditation.pendingCompletion != nil
    }

    private func recordMeditation(minutes: Int, startedAt: Date, endedAt: Date) {
        let session = MeditationSession(plannedMinutes: minutes, startedAt: startedAt)
        session.endedAt = endedAt
        session.completed = true
        context.insert(session)
        try? context.save()

        ringInBackground(endedAt: endedAt, phase: FocusActivityAttributes.meditationPhase, id: Self.meditationNotificationID)
    }

    private func record(phase: FocusPhaseKind, minutes: Int, endedAt: Date) {
        if phase == .work {
            let session = FocusSession(phase: phase, plannedMinutes: minutes, startedAt: endedAt)
            session.completed = true
            session.endedAt = endedAt
            context.insert(session)
            try? context.save()

            ringInBackground(endedAt: endedAt, phase: phase.rawValue, id: Self.notificationID)
        }

        if phase != .work,
           UIApplication.shared.applicationState == .active,
           Date().timeIntervalSince(endedAt) < 2 {
            LPHaptics.timerEnded()
        }
    }

    private func ringInBackground(endedAt: Date, phase: String, id: String) {
        let appState = UIApplication.shared.applicationState
        guard appState != .active else { return }
        let wasArmed = LPFocusAlarmSound.isArmed
        LPFocusAlarmSound.startAlarmLoop()
        beginBackgroundTaskIfNeeded()

        guard appState == .background, wasArmed, Date().timeIntervalSince(endedAt) < Self.fallbackDelay else { return }
        postRingingNotification(phase: phase, id: id)
    }

    /// The alarm is already playing, so swap the fallback alert for a banner that only vibrates.
    private func postRingingNotification(phase: String, id: String) {
        let previous = syncTask
        syncTask = Task {
            await previous?.value
            guard UIApplication.shared.applicationState == .background else { return }
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [id])
            let content = Self.notificationContent(phase: phase)
            content.sound = LPFocusAlarmSound.vibrationOnlyNotificationSound
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
        }
    }

    /// Gives the in-app alarm time to start before the fallback notification sounds.
    private static let fallbackDelay: TimeInterval = 3

    private func sync() {
        let snapshot = engine.snapshot
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }

        if let data = try? JSONEncoder().encode(meditation.snapshot) {
            UserDefaults.standard.set(data, forKey: Self.meditationStorageKey)
        }

        let state = activityState()
        let meditationState = meditationActivityState()
        let pendingMeditationEnd = meditation.pendingCompletion != nil
        let isForeground = UIApplication.shared.applicationState != .background

        // Serialize updates so rapid taps can't leave things out of order.
        let previous = syncTask
        let pendingWorkEnd = engine.pendingWorkCompletion != nil

        // Update audio right away; the notification work below can be delayed.
        if hasPendingEnd {
            if isForeground || LPFocusAlarmSound.isArmed { LPFocusAlarmSound.startAlarmLoop() }
        } else {
            LPFocusAlarmSound.stopAlarmLoop()
        }
        LPFocusAlarmSound.setArmed((engine.isRunning && engine.phase == .work) || meditation.isRunning)
        let extraDelay = LPFocusAlarmSound.isArmed ? Self.fallbackDelay : 0
        syncTask = Task { [weak self] in
            await previous?.value
            await Self.updateActivity(state, isMeditation: false)
            await Self.updateActivity(meditationState, isMeditation: true)
            await Self.updateNotifications(
                state: meditationState,
                pendingWorkEnd: pendingMeditationEnd,
                isForeground: isForeground,
                extraDelay: extraDelay,
                id: Self.meditationNotificationID
            )
            await Self.updateNotifications(
                state: state,
                pendingWorkEnd: pendingWorkEnd,
                isForeground: isForeground,
                extraDelay: extraDelay
            )
            let anyPending = pendingWorkEnd || pendingMeditationEnd
            if anyPending { self?.beginBackgroundTaskIfNeeded() }
            let idle = (state?.isPaused ?? true) && (meditationState?.isPaused ?? true)
            if idle && !anyPending { self?.endBackgroundTask() }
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

    private func meditationActivityState() -> FocusActivityAttributes.ContentState? {
        let phase = FocusActivityAttributes.meditationPhase
        // Like focus, keep the Live Activity at 00:00 until the user acknowledges the end.
        if let minutes = meditation.pendingCompletion {
            let end = Date()
            return .init(phase: phase, startDate: end.addingTimeInterval(-TimeInterval(minutes * 60)), endDate: end, pausedRemaining: 0)
        }
        guard meditation.hasStarted else { return nil }
        let total = TimeInterval(meditation.totalSeconds)
        if let end = meditation.endDate {
            return .init(phase: phase, startDate: end.addingTimeInterval(-total), endDate: end, pausedRemaining: nil)
        }
        let end = Date().addingTimeInterval(TimeInterval(meditation.secondsRemaining))
        return .init(phase: phase, startDate: end.addingTimeInterval(-total), endDate: end, pausedRemaining: meditation.secondsRemaining)
    }

    private static func updateActivity(_ state: FocusActivityAttributes.ContentState?, isMeditation: Bool) async {
        let activities = Activity<FocusActivityAttributes>.activities.filter {
            ($0.content.state.phase == FocusActivityAttributes.meditationPhase) == isMeditation
        }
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
        isForeground: Bool,
        extraDelay: TimeInterval,
        id: String = FocusTimerCoordinator.notificationID
    ) async {
        let center = UNUserNotificationCenter.current()

        // In the background a just-finished session must keep its notification, since that is the alert.
        if isForeground || state != nil {
            center.removePendingNotificationRequests(withIdentifiers: [id])
        }

        guard !pendingWorkEnd, let state, !state.isPaused else { return }
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return }

        let delay = state.endDate.timeIntervalSinceNow
        guard delay > 0 else { return }

        let content = notificationContent(phase: state.phase)
        let isBreak = state.phase != FocusPhaseKind.work.rawValue && state.phase != FocusActivityAttributes.meditationPhase
        let fireIn = max(1, delay + (isBreak ? 0 : extraDelay))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireIn, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private static func notificationContent(phase: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        if phase == FocusActivityAttributes.meditationPhase {
            content.title = "Meditation complete"
            content.body = "Take a moment before returning to your day."
            content.sound = LPFocusAlarmSound.notificationSound
        } else if phase == FocusPhaseKind.work.rawValue {
            content.title = "Focus session complete"
            content.body = "Open Life Pocket to start your break."
            content.sound = LPFocusAlarmSound.notificationSound
        } else {
            content.title = "Break is over"
            content.body = "Ready for your next focus session?"
            content.sound = .default
            content.categoryIdentifier = "lp.break"
        }
        return content
    }
}

// Uses the completion-handler callbacks on purpose. The `async` versions can finish off the main
// thread, which makes UIKit abort when the user taps a notification.
private nonisolated final class FocusNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    @MainActor var onOpen: ((String) -> Void)?

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let id = notification.request.identifier
        let isBreak = notification.request.content.categoryIdentifier == "lp.break"
        if !isBreak, id.hasPrefix("lp.focus.finished") || id == "lp.mental.finished" {
            DispatchQueue.main.async {
                MainActor.assumeIsolated { LPFocusAlarmSound.startAlarmLoop() }
                completionHandler([.banner])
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
        let id = response.notification.request.identifier
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.onOpen?(id) }
            completionHandler()
        }
    }
}
