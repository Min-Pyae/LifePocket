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
                    .lpStaggeredAppear(index: 0)
                timerRing
                    .lpStaggeredAppear(index: 1)
                controls
                    .lpStaggeredAppear(index: 2)
                sessionCount
                    .lpStaggeredAppear(index: 3)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lpScreenBackground()
            .navigationTitle("Focus")
            .lpSkyNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .buttonStyle(.lpPressable)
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
            .id(engine.phase)
            .transition(.push(from: .bottom).combined(with: .opacity))
            .animation(LPMotion.spring, value: engine.phase)
    }

    private var timerRing: some View {
        LPFocusTimerRing(
            progress: engine.progress,
            displayTime: engine.displayTime,
            phaseColor: phaseColor,
            isRunning: engine.isRunning
        )
        .padding(.top, 8)
    }

    private var controls: some View {
        HStack(spacing: 24) {
            Button("Reset") {
                withAnimation(LPMotion.spring) {
                    engine.resetToPhase(engine.phase)
                }
            }
            .buttonStyle(.bordered)
            .tint(LPColor.textSecondary)

            Button(engine.isRunning ? "Pause" : "Start") {
                withAnimation(LPMotion.snappy) {
                    if engine.isRunning {
                        engine.pause()
                    } else {
                        engine.start()
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(LPColor.brand)
            .controlSize(.large)
            .sensoryFeedback(.impact(weight: .medium), trigger: engine.isRunning)

            Button("Skip") {
                withAnimation(LPMotion.spring) {
                    engine.skip()
                }
            }
            .buttonStyle(.bordered)
            .tint(LPColor.coral)
        }
    }

    private var sessionCount: some View {
        Label("\(engine.completedWorkSessions) focus blocks today", systemImage: "checkmark.seal")
            .font(.subheadline)
            .foregroundStyle(LPColor.textSecondary)
            .contentTransition(.numericText())
            .animation(LPMotion.gentle, value: engine.completedWorkSessions)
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
        .presentationDetents([.medium])
    }
}

#Preview {
    FocusView(engine: PomodoroEngine())
        .modelContainer(LifePocketSchema.previewContainer)
}