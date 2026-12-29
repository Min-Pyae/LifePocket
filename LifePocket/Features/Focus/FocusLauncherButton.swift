//
//  FocusLauncherButton.swift
//  LifePocket
//

import SwiftUI

struct FocusLauncher {
    let engine: PomodoroEngine
    let open: () -> Void
}

extension EnvironmentValues {
    @Entry var focusLauncher: FocusLauncher?
}

extension View {
    /// Floats the Focus button at the bottom trailing corner, just above the tab bar.
    /// Shows only when a `focusLauncher` is in the environment.
    func lpFocusButton() -> some View {
        modifier(FocusLauncherModifier())
    }
}

private struct FocusLauncherModifier: ViewModifier {
    @Environment(\.focusLauncher) private var launcher

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, alignment: .trailing, spacing: 0) {
            if let launcher {
                FocusLauncherButton(engine: launcher.engine, action: launcher.open)
                    .padding(.trailing, 20)
                    .padding(.bottom, 12)
            }
        }
    }
}

private struct FocusLauncherButton: View {
    let engine: PomodoroEngine
    let action: () -> Void

    private var color: Color {
        guard engine.hasStarted else { return LPColor.brand }
        switch engine.phase {
        case .work: return LPColor.brand
        case .shortBreak: return LPColor.money
        case .longBreak: return LPColor.coral
        }
    }

    var body: some View {
        Button {
            LPHaptics.lightTap()
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: engine.hasStarted && !engine.isRunning ? "pause.fill" : "timer")
                    .font(.system(size: 20, weight: .semibold))
                Text(engine.hasStarted ? engine.displayTime : "Focus")
                    .font(.system(.headline, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
            }
            .foregroundStyle(LPColor.card)
            .padding(.horizontal, 18)
            .frame(minHeight: 52)
            .background(color, in: Capsule())
            .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
            .contentShape(Capsule())
        }
        .buttonStyle(.lpPressable)
        .animation(.smooth(duration: 0.3), value: engine.hasStarted)
        .accessibilityLabel("Focus timer")
        .accessibilityValue(engine.hasStarted ? "\(engine.displayTime) remaining" : "")
    }
}
