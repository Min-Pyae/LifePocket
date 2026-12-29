//
//  FocusTimerSettingsForm.swift
//  LifePocket
//

import SwiftUI

/// Timer setting rows only (no `Section`) — embed inside `List`/`Form` sections from the parent.
struct FocusTimerSettingsContent: View {
    @Bindable var engine: PomodoroEngine

    var body: some View {
        Group {
            DurationRow(title: "Work", minutes: $engine.settings.workMinutes, maxHours: 5)
            DurationRow(title: "Short break", minutes: $engine.settings.shortBreakMinutes, maxMinutes: PreferencesStore.maxBreakMinutes)
            DurationRow(title: "Long break", minutes: $engine.settings.longBreakMinutes, maxMinutes: PreferencesStore.maxBreakMinutes)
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

/// A duration row with a minutes slider, plus an hours slider when `maxHours` is set.
private struct DurationRow: View {
    let title: String
    @Binding var minutes: Int
    var maxHours = 0
    var maxMinutes = 59

    private var hasHours: Bool { maxHours > 0 }
    private var hours: Int { hasHours ? minutes / 60 : 0 }
    private var remainder: Int { hasHours ? minutes % 60 : minutes }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(LPColor.textPrimary)
                Spacer(minLength: 8)
                Text(summary)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.tint)
            }

            if hasHours {
                slider("Hours", value: hours, in: 0...maxHours) { newHours in
                    minutes = max(1, newHours * 60 + remainder)
                }
                slider("Minutes", value: remainder, in: 0...maxMinutes) { newMinutes in
                    minutes = max(1, hours * 60 + newMinutes)
                }
            } else {
                slider(nil, value: minutes, in: 1...maxMinutes) { minutes = $0 }
            }
        }
        .padding(.vertical, 4)
    }

    private var summary: String {
        if hours == 0 { return "\(remainder) min" }
        if remainder == 0 { return "\(hours) hr" }
        return "\(hours) hr \(remainder) min"
    }

    private func slider(_ label: String?, value: Int, in range: ClosedRange<Int>, set: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 12) {
            if let label {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(width: 54, alignment: .leading)
                    .accessibilityHidden(true)
            }
            // No `step`, which would draw a tick mark for every minute.
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { newValue in
                        let rounded = Int(newValue.rounded())
                        if rounded != value { set(rounded) }
                    }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound)
            )
            .accessibilityLabel("\(title) \((label ?? "minutes").lowercased())")
            .accessibilityValue("\(value)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: set(min(range.upperBound, value + 1))
                case .decrement: set(max(range.lowerBound, value - 1))
                @unknown default: break
                }
            }
            if label != nil {
                Text("\(value)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(width: 24, alignment: .trailing)
                    .accessibilityHidden(true)
            }
        }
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