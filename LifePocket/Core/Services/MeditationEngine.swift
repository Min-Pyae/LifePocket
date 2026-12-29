//
//  MeditationEngine.swift
//  LifePocket
//

import Foundation
import Observation

@Observable
final class MeditationEngine {
    static let maxMinutes = 120

    private(set) var durationMinutes: Int = 10
    private(set) var isRunning = false
    private(set) var secondsRemaining: Int = 10 * 60
    private(set) var totalSeconds: Int = 10 * 60
    private(set) var transitionCount = 0
    private(set) var hasStarted = false
    /// Minutes of a finished session, held until the user acknowledges it.
    private(set) var pendingCompletion: Int?

    /// Everything needed to pick a session back up after the app is closed.
    nonisolated struct Snapshot: Codable, Equatable {
        var totalSeconds: Int
        var endDate: Date?
        var pausedRemaining: TimeInterval
        var startedAt: Date?
        var pendingCompletion: Int?
    }

    /// Planned minutes, start, and end when a session finishes naturally.
    var onSessionCompleted: ((Int, Date, Date) -> Void)?
    /// Called after any change to the timer's state.
    var onStateChange: (() -> Void)?

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private(set) var endDate: Date?
    @ObservationIgnored private var pausedRemaining: TimeInterval = 10 * 60
    @ObservationIgnored private var sessionStartedAt: Date?

    var progress: Double { progress(at: Date()) }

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

    var snapshot: Snapshot {
        Snapshot(
            totalSeconds: totalSeconds,
            endDate: endDate,
            pausedRemaining: pausedRemaining,
            startedAt: sessionStartedAt,
            pendingCompletion: pendingCompletion
        )
    }

    func restore(_ snapshot: Snapshot) {
        guard snapshot.totalSeconds > 0 else { return }
        if let pending = snapshot.pendingCompletion {
            pendingCompletion = pending
            return
        }
        guard let started = snapshot.startedAt else { return }
        stopTimer()
        totalSeconds = snapshot.totalSeconds
        sessionStartedAt = started
        hasStarted = true
        pausedRemaining = min(TimeInterval(totalSeconds), max(0, snapshot.pausedRemaining))
        secondsRemaining = Int(pausedRemaining.rounded(.up))
        transitionCount += 1
        if let end = snapshot.endDate {
            endDate = end
            isRunning = true
            scheduleTimer()
            tick()
        }
    }

    func configure(minutes: Int) {
        let clamped = min(Self.maxMinutes, max(1, minutes))
        durationMinutes = clamped
        guard !isRunning, !hasStarted else { return }
        applyDuration(clamped)
    }

    func start() {
        guard !isRunning, pendingCompletion == nil else { return }
        if sessionStartedAt == nil { sessionStartedAt = Date() }
        endDate = Date().addingTimeInterval(pausedRemaining)
        isRunning = true
        hasStarted = true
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

    func reset() {
        clear()
        pendingCompletion = nil
        onStateChange?()
    }

    func acknowledgeCompletion() {
        guard pendingCompletion != nil else { return }
        pendingCompletion = nil
        onStateChange?()
    }

    func refresh() {
        tick()
    }

    private func clear() {
        stopTimer()
        sessionStartedAt = nil
        hasStarted = false
        applyDuration(durationMinutes)
        transitionCount += 1
    }

    private func applyDuration(_ minutes: Int) {
        totalSeconds = minutes * 60
        secondsRemaining = totalSeconds
        pausedRemaining = TimeInterval(totalSeconds)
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
            completeSession()
            return
        }
        let whole = Int(left.rounded(.up))
        if whole != secondsRemaining { secondsRemaining = whole }
    }

    private func completeSession() {
        let ended = endDate ?? Date()
        let started = sessionStartedAt ?? ended.addingTimeInterval(-TimeInterval(totalSeconds))
        let minutes = max(1, totalSeconds / 60)
        clear()
        pendingCompletion = minutes
        onSessionCompleted?(minutes, started, ended)
        onStateChange?()
    }
}
