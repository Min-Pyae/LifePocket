//
//  FocusView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct FocusView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Bindable var engine: PomodoroEngine
    var focus: FocusTimerCoordinator?

    @State private var showingSettings = false

    private var smooth: Animation? { reduceMotion ? nil : .smooth(duration: 0.4) }

    var body: some View {
        NavigationStack {
            Group {
                if verticalSizeClass == .compact {
                    HStack(spacing: 40) {
                        timerRing
                        VStack(spacing: 20) {
                            phaseLabel
                            controls
                            sessionCount
                        }
                    }
                } else {
                    VStack(spacing: 28) {
                        phaseLabel
                            .lpStaggeredAppear(index: 0)
                        timerRing
                            .lpStaggeredAppear(index: 1)
                        controls
                            .lpStaggeredAppear(index: 2)
                        sessionCount
                            .lpStaggeredAppear(index: 3)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(smooth, value: engine.phase)
            .animation(smooth, value: engine.isRunning)
            .animation(smooth, value: engine.hasStarted)
            .lpScreenBackground()
            .navigationTitle("Focus")
            .navigationBarTitleDisplayMode(.inline)
            .lpSkyNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down").lpWallpaperText()
                    }
                    .accessibilityLabel("Close focus timer")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3").lpWallpaperText()
                    }
                    .accessibilityLabel("Timer settings")
                }
            }
            .sheet(isPresented: $showingSettings) {
                FocusSettingsSheet(engine: engine)
            }
            .lpAreaAccent(.focus)
        }
    }

    private var phaseLabel: some View {
        HStack(spacing: 8) {
            Image(systemName: phaseSymbol)
                .contentTransition(.symbolEffect(.replace))
            Text(phaseTitle)
                .contentTransition(.opacity)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(phaseColor)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(phaseColor.opacity(0.14), in: Capsule())
        .lpWallpaperBacking(in: Capsule())
    }

    private var timerRing: some View {
        LPFocusTimerRing(
            phaseColor: phaseColor,
            isRunning: engine.isRunning,
            transitionCount: engine.transitionCount,
            displayTime: engine.displayTime,
            status: status,
            progress: { [engine] in engine.progress(at: $0) }
        )
        .padding(8)
    }

    private var controls: some View {
        let isPending = engine.pendingWorkCompletion != nil
        return HStack(alignment: .top, spacing: 32) {
            LPTimerSecondaryControl(title: "Reset", symbol: "arrow.counterclockwise") {
                LPHaptics.stopFocusEndPulses()
                focus?.cancelWorkEndAlertNotifications()
                engine.resetToPhase(engine.phase)
            }
            .disabled(!engine.hasStarted && !isPending)
            .opacity(engine.hasStarted || isPending ? 1 : 0.4)

            LPTimerPrimaryControl(title: primaryTitle, isRunning: engine.isRunning, color: phaseColor) {
                if isPending { return }
                if engine.isRunning {
                    engine.pause()
                } else {
                    engine.start()
                }
            }
            .disabled(isPending)
            .opacity(isPending ? 0.4 : 1)

            LPTimerSecondaryControl(title: "Skip", symbol: "forward.end.fill") {
                LPHaptics.stopFocusEndPulses()
                focus?.cancelWorkEndAlertNotifications()
                engine.skip()
            }
            .accessibilityHint("Moves to the next phase")
        }
    }

    private var sessionCount: some View {
        let length = max(1, engine.settings.sessionsUntilLongBreak)
        let done = engine.cycleProgress

        return VStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(0..<length, id: \.self) { index in
                    Capsule()
                        .fill(index < done ? phaseColor : LPColor.cardStroke)
                        .frame(width: index == done && engine.phase == .work ? 22 : 8, height: 8)
                        .overlay {
                            if index == done && engine.phase == .work {
                                Capsule().fill(phaseColor.opacity(0.35))
                            }
                        }
                }
            }
            .accessibilityHidden(true)

            Text(sessionSummary)
                .font(.subheadline)
                .lpWallpaperText(LPColor.textSecondary)
                .contentTransition(.numericText())
        }
        .animation(smooth, value: engine.completedWorkSessions)
    }

    private var sessionSummary: String {
        let count = engine.completedWorkSessions
        if count == 0 { return "No focus blocks completed yet" }
        return count == 1 ? "1 focus block completed" : "\(count) focus blocks completed"
    }

    private var primaryTitle: String {
        if engine.isRunning { return "Pause" }
        return engine.hasStarted ? "Resume" : "Start"
    }

    private var status: String {
        if engine.pendingWorkCompletion != nil {
            return engine.phase == .work ? "Session complete" : "Break complete"
        }
        if engine.isRunning { return engine.phase == .work ? "Stay focused" : "Take a breather" }
        return engine.hasStarted ? "Paused" : "Ready"
    }

    private var phaseTitle: String {
        switch engine.phase {
        case .work: "Deep work"
        case .shortBreak: "Short break"
        case .longBreak: "Long break"
        }
    }

    private var phaseSymbol: String {
        switch engine.phase {
        case .work: "brain.head.profile"
        case .shortBreak: "cup.and.saucer.fill"
        case .longBreak: "leaf.fill"
        }
    }

    private var phaseColor: Color {
        switch engine.phase {
        case .work: LPColor.brand
        case .shortBreak: LPColor.money
        case .longBreak: LPColor.coral
        }
    }
}

private struct FocusSettingsSheet: View {
    @Bindable var engine: PomodoroEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                FocusTimerSettingsForm(engine: engine)
            }
            .navigationTitle("Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .lpAreaAccent(.focus)
        }
        .presentationDetents([.large])
    }
}

#Preview {
    FocusView(engine: PomodoroEngine())
        .modelContainer(LifePocketSchema.previewContainer)
}