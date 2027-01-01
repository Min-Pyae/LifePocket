//
//  PomodoroEngine.swift
//  LifePocket
//

import Foundation
import Observation

@Observable
final class PomodoroEngine {
    struct Settings {
        var workMinutes: Int = 25
        var shortBreakMinutes: Int = 5
        var longBreakMinutes: Int = 15
        var sessionsUntilLongBreak: Int = 4
    }

    private(set) var phase: FocusPhaseKind = .work
    private(set) var isRunning = false
    private(set) var secondsRemaining: Int = 25 * 60
    private(set) var completedWorkSessions = 0
    /// Length of the current session, fixed when the session is set up.
    private(set) var totalSeconds: Int = 25 * 60
    /// Changes whenever the timer jumps (reset, skip, or a finished session).
    private(set) var transitionCount = 0
    /// Next phase after a finished session, held until the user acknowledges it.
    private(set) var pendingWorkCompletion: FocusPhaseKind?

    /// Everything needed to pick a session back up after the app is closed.
    nonisolated struct Snapshot: Codable, Equatable {
        var phase: String
        var totalSeconds: Int
        var endDate: Date?
        var pausedRemaining: TimeInterval
        var completedWorkSessions: Int
        var savedAt: Date
    }

    var settings = Settings()
    /// Called with the phase, its length in minutes, and the moment it ended.
    var onSessionFinished: ((FocusPhaseKind, Int, Date) -> Void)?
    /// Called after any change to the timer's state.
    var onStateChange: (() -> Void)?

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private(set) var endDate: Date?
    private var pausedRemaining: TimeInterval = 25 * 60

    /// True once the current session has been started and not reset.
    var hasStarted: Bool { isRunning || pausedRemaining < TimeInterval(totalSeconds) }

    var progress: Double { progress(at: Date()) }

    /// Fraction of the session elapsed, precise enough for per-frame drawing.
    func progress(at date: Date) -> Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, 1 - remaining(at: date) / TimeInterval(totalSeconds)))
    }

    var displayTime: String {
        let h = secondsRemaining / 3600
        let m = (secondsRemaining % 3600) / 60
        let s = secondsRemaining % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    /// Completed sessions within the current cycle leading up to a long break.
    var cycleProgress: Int {
        let length = max(1, settings.sessionsUntilLongBreak)
        if phase == .longBreak { return length }
        return completedWorkSessions % length
    }

    var snapshot: Snapshot {
        Snapshot(
            phase: phase.rawValue,
            totalSeconds: totalSeconds,
            endDate: endDate,
            pausedRemaining: pausedRemaining,
            completedWorkSessions: completedWorkSessions,
            savedAt: Date()
        )
    }

    /// Restores a saved session. One that ended while the app was closed is completed here.
    func restore(_ snapshot: Snapshot) {
        guard let savedPhase = FocusPhaseKind(rawValue: snapshot.phase), snapshot.totalSeconds > 0 else { return }
        stopTimer()
        phase = savedPhase
        totalSeconds = snapshot.totalSeconds
        pausedRemaining = min(TimeInterval(totalSeconds), max(0, snapshot.pausedRemaining))
        secondsRemaining = Int(pausedRemaining.rounded(.up))
        completedWorkSessions = Calendar.current.isDateInToday(snapshot.savedAt) ? snapshot.completedWorkSessions : 0
        transitionCount += 1

        if let savedEnd = snapshot.endDate {
            endDate = savedEnd
            isRunning = true
            scheduleTimer()
            tick()
        }
    }

    /// Brings the countdown up to date, for example when returning to the foreground.
    func refresh() {
        tick()
    }

    func configure(from settings: Settings) {
        self.settings = settings
        if !hasStarted {
            resetToPhase(phase)
        }
    }

    func start() {
        guard !isRunning, pendingWorkCompletion == nil else { return }
        endDate = Date().addingTimeInterval(pausedRemaining)
        isRunning = true
        scheduleTimer()
        onStateChange?()
    }

    func pause() {
        guard isRunning else { return }
        tick()
        guard isRunning else { return }
        pausedRemaining = remaining(at: Date())
        secondsRemaining = Int(pausedRemaining.rounded(.up))
        stopTimer()
        onStateChange?()
    }

    func resetToPhase(_ newPhase: FocusPhaseKind) {
        load(newPhase)
        onStateChange?()
    }

    private func load(_ newPhase: FocusPhaseKind) {
        pendingWorkCompletion = nil
        stopTimer()
        phase = newPhase
        totalSeconds = plannedSeconds(for: newPhase)
        secondsRemaining = totalSeconds
        pausedRemaining = TimeInterval(totalSeconds)
        transitionCount += 1
    }

    func skip() {
        if pendingWorkCompletion != nil {
            pendingWorkCompletion = nil
            load(.work)
            onStateChange?()
            return
        }
        finishCurrentPhase(userSkipped: true)
    }

    func acknowledgeWorkCompletion() {
        guard let next = pendingWorkCompletion else { return }
        pendingWorkCompletion = nil
        load(next)
        onStateChange?()
    }

    private func remaining(at date: Date) -> TimeInterval {
        guard isRunning, let endDate else { return pausedRemaining }
        return min(TimeInterval(totalSeconds), max(0, endDate.timeIntervalSince(date)))
    }

    private func stopTimer() {
        isRunning = false
        endDate = nil
        timer?.invalidate()
        timer = nil
    }

    private func scheduleTimer() {
        timer?.invalidate()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.02
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        guard isRunning else { return }
        let left = remaining(at: Date())
        if left <= 0 {
            finishCurrentPhase(userSkipped: false)
            return
        }
        let whole = Int(left.rounded(.up))
        if whole != secondsRemaining { secondsRemaining = whole }
    }

    private func finishCurrentPhase(userSkipped: Bool) {
        if !userSkipped {
            onSessionFinished?(phase, totalSeconds / 60, endDate ?? Date())
        }
        switch phase {
        case .work:
            var next = FocusPhaseKind.shortBreak
            if !userSkipped {
                completedWorkSessions += 1
                if completedWorkSessions.isMultiple(of: max(1, settings.sessionsUntilLongBreak)) {
                    next = .longBreak
                }
                stopTimer()
                secondsRemaining = 0
                pausedRemaining = 0
                pendingWorkCompletion = next
                onStateChange?()
                return
            }
            load(next)
        case .shortBreak, .longBreak:
            if !userSkipped {
                stopTimer()
                secondsRemaining = 0
                pausedRemaining = 0
                pendingWorkCompletion = .work
                onStateChange?()
                return
            }
            load(.work)
        }
        onStateChange?()
    }

    private func plannedSeconds(for phase: FocusPhaseKind) -> Int {
        switch phase {
        case .work: settings.workMinutes * 60
        case .shortBreak: settings.shortBreakMinutes * 60
        case .longBreak: settings.longBreakMinutes * 60
        }
    }
}
