//
//  FocusView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct FocusView: View {
    @Environment(\.modelContext) private var context
    @Bindable var engine: PomodoroEngine

    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                phaseLabel
                timerRing
                controls
                sessionCount
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lpScreenBackground()
            .navigationTitle("Focus")
            .toolbarBackground(LPColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                FocusSettingsSheet(engine: engine)
            }
            .onAppear {
                wireSessionPersistence()
            }
            .lpAreaAccent(.focus)
        }
    }

    private var phaseLabel: some View {
        Text(phaseTitle)
            .font(.title3.weight(.semibold))
            .foregroundStyle(phaseColor)
    }

    private var timerRing: some View {
        ZStack {
            Circle()
                .stroke(LPColor.cardStroke, lineWidth: 14)
            Circle()
                .trim(from: 0, to: engine.progress)
                .stroke(phaseColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.35), value: engine.progress)
            Text(engine.displayTime)
                .font(.system(size: 48, weight: .light, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(LPColor.textPrimary)
        }
        .frame(width: 260, height: 260)
        .padding(.top, 8)
    }

    private var controls: some View {
        HStack(spacing: 24) {
            Button("Reset") {
                engine.resetToPhase(engine.phase)
            }
            .buttonStyle(.bordered)
            .tint(LPColor.textSecondary)

            Button(engine.isRunning ? "Pause" : "Start") {
                if engine.isRunning {
                    engine.pause()
                } else {
                    engine.start()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(LPColor.brand)
            .controlSize(.large)

            Button("Skip") {
                engine.skip()
            }
            .buttonStyle(.bordered)
            .tint(LPColor.coral)
        }
    }

    private var sessionCount: some View {
        Label("\(engine.completedWorkSessions) focus blocks today", systemImage: "checkmark.seal")
            .font(.subheadline)
            .foregroundStyle(LPColor.textSecondary)
    }

    private var phaseTitle: String {
        switch engine.phase {
        case .work: "Deep work"
        case .shortBreak: "Short break"
        case .longBreak: "Long break"
        }
    }

    private var phaseColor: Color {
        switch engine.phase {
        case .work: LPColor.brand
        case .shortBreak: LPColor.brand.opacity(0.55)
        case .longBreak: LPColor.coral
        }
    }

    private func wireSessionPersistence() {
        engine.onSessionFinished = { phase, minutes in
            let session = FocusSession(phase: phase, plannedMinutes: minutes)
            session.completed = true
            session.endedAt = Date()
            context.insert(session)
            try? context.save()
        }
    }
}

private struct FocusSettingsSheet: View {
    @Bindable var engine: PomodoroEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Stepper("Work: \(engine.settings.workMinutes) min", value: $engine.settings.workMinutes, in: 5...90, step: 5)
                Stepper("Short break: \(engine.settings.shortBreakMinutes) min", value: $engine.settings.shortBreakMinutes, in: 3...30, step: 1)
                Stepper("Long break: \(engine.settings.longBreakMinutes) min", value: $engine.settings.longBreakMinutes, in: 10...45, step: 5)
                Stepper("Sessions until long break: \(engine.settings.sessionsUntilLongBreak)", value: $engine.settings.sessionsUntilLongBreak, in: 2...8)
            }
            .navigationTitle("Timer")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        engine.configure(from: engine.settings)
                        dismiss()
                    }
                }
            }
            .lpAreaAccent(.focus)
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    FocusView(engine: PomodoroEngine())
        .modelContainer(LifePocketSchema.previewContainer)
}