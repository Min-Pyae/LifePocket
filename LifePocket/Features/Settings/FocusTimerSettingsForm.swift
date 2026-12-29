//
//  FocusTimerSettingsForm.swift
//  LifePocket
//

import SwiftUI

/// Stepper rows only (no `Section`) — embed inside `List`/`Form` sections from the parent.
struct FocusTimerSettingsContent: View {
    @Bindable var engine: PomodoroEngine

    var body: some View {
        Group {
            Stepper(
                "Work: \(engine.settings.workMinutes) min",
                value: $engine.settings.workMinutes,
                in: 5...90,
                step: 5
            )
            Stepper(
                "Short break: \(engine.settings.shortBreakMinutes) min",
                value: $engine.settings.shortBreakMinutes,
                in: 3...30,
                step: 1
            )
            Stepper(
                "Long break: \(engine.settings.longBreakMinutes) min",
                value: $engine.settings.longBreakMinutes,
                in: 10...45,
                step: 5
            )
            Stepper(
                "Sessions until long break: \(engine.settings.sessionsUntilLongBreak)",
                value: $engine.settings.sessionsUntilLongBreak,
                in: 2...8
            )
        }
        .onChange(of: engine.settings.workMinutes) { _, _ in persist() }
        .onChange(of: engine.settings.shortBreakMinutes) { _, _ in persist() }
        .onChange(of: engine.settings.longBreakMinutes) { _, _ in persist() }
        .onChange(of: engine.settings.sessionsUntilLongBreak) { _, _ in persist() }
    }

    private func persist() {
        PreferencesStore.persistFocusSettings(from: engine)
    }
}

/// Focus tab sheet — full form with section chrome.
struct FocusTimerSettingsForm: View {
    @Bindable var engine: PomodoroEngine

    var body: some View {
        Section {
            FocusTimerSettingsContent(engine: engine)
        } header: {
            Text("Focus timer")
        } footer: {
            Text("Changes apply the next time you reset or start a session.")
                .foregroundStyle(LPColor.textSecondary)
        }
    }
}