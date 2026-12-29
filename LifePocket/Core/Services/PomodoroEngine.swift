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

    var settings = Settings()
    var onSessionFinished: ((FocusPhaseKind, Int) -> Void)?

    private var timer: Timer?
    private var activeSessionStart: Date?

    var progress: Double {
        let total = plannedSeconds(for: phase)
        guard total > 0 else { return 0 }
        return 1 - Double(secondsRemaining) / Double(total)
    }

    var displayTime: String {
        let m = secondsRemaining / 60
        let s = secondsRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    func configure(from settings: Settings) {
        self.settings = settings
        if !isRunning {
            resetToPhase(.work)
        }
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        activeSessionStart = Date()
        scheduleTimer()
    }

    func pause() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    func resetToPhase(_ newPhase: FocusPhaseKind) {
        pause()
        phase = newPhase
        secondsRemaining = plannedSeconds(for: newPhase)
        activeSessionStart = nil
    }

    func skip() {
        finishCurrentPhase(userSkipped: true)
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.tick()
            }
        }
    }

    @MainActor
    private func tick() {
        guard isRunning else { return }
        if secondsRemaining > 0 {
            secondsRemaining -= 1
        } else {
            finishCurrentPhase(userSkipped: false)
        }
    }

    @MainActor
    private func finishCurrentPhase(userSkipped: Bool) {
        let finishedPhase = phase
        pause()

        if finishedPhase == .work, !userSkipped {
            completedWorkSessions += 1
            onSessionFinished?(.work, settings.workMinutes)
        }

        switch finishedPhase {
        case .work:
            if completedWorkSessions.isMultiple(of: settings.sessionsUntilLongBreak) {
                phase = .longBreak
                secondsRemaining = plannedSeconds(for: .longBreak)
            } else {
                phase = .shortBreak
                secondsRemaining = plannedSeconds(for: .shortBreak)
            }
        case .shortBreak, .longBreak:
            phase = .work
            secondsRemaining = plannedSeconds(for: .work)
        }
        activeSessionStart = nil
    }

    private func plannedSeconds(for phase: FocusPhaseKind) -> Int {
        switch phase {
        case .work: settings.workMinutes * 60
        case .shortBreak: settings.shortBreakMinutes * 60
        case .longBreak: settings.longBreakMinutes * 60
        }
    }
}