//
//  MeditationEngine.swift
//  LifePocket
//

import Foundation
import Observation

@Observable
final class MeditationEngine {
    private(set) var durationMinutes: Int = 10
    private(set) var isRunning = false
    private(set) var secondsRemaining: Int = 10 * 60
    private(set) var totalSeconds: Int = 10 * 60
    private(set) var transitionCount = 0
    private(set) var hasStarted = false

    /// Planned minutes, start, and end when a session finishes naturally.
    var onSessionCompleted: ((Int, Date, Date) -> Void)?

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var endDate: Date?
    @ObservationIgnored private var pausedRemaining: TimeInterval = 10 * 60
    @ObservationIgnored private var sessionStartedAt: Date?

    var progress: Double { progress(at: Date()) }

    func progress(at date: Date) -> Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, 1 - remaining(at: date) / TimeInterval(totalSeconds)))
    }

    var displayTime: String {
        let m = secondsRemaining / 60
        let s = secondsRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    func configure(minutes: Int) {
        let clamped = min(60, max(1, minutes))
        durationMinutes = clamped
        guard !isRunning, !hasStarted else { return }
        applyDuration(clamped)
    }

    func start() {
        guard !isRunning else { return }
        if sessionStartedAt == nil { sessionStartedAt = Date() }
        endDate = Date().addingTimeInterval(pausedRemaining)
        isRunning = true
        hasStarted = true
        scheduleTimer()
    }

    func pause() {
        guard isRunning else { return }
        tick()
        guard isRunning else { return }
        pausedRemaining = remaining(at: Date())
        secondsRemaining = Int(pausedRemaining.rounded(.up))
        stopTimer()
    }

    func reset() {
        stopTimer()
        sessionStartedAt = nil
        hasStarted = false
        applyDuration(durationMinutes)
        transitionCount += 1
    }

    func refresh() {
        tick()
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
        let started = sessionStartedAt ?? Date()
        let ended = Date()
        stopTimer()
        onSessionCompleted?(durationMinutes, started, ended)
        sessionStartedAt = nil
        hasStarted = false
        applyDuration(durationMinutes)
        transitionCount += 1
    }
}