//
//  MainTabView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

private enum AppTab: Hashable {
    case home, tasks, habits, focus, life
}

struct MainTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var pomodoro: PomodoroEngine
    @State private var selectedTab: AppTab = .home
    private let focus: FocusTimerCoordinator?

    init(focus: FocusTimerCoordinator? = nil) {
        self.focus = focus
        _pomodoro = State(initialValue: focus?.engine ?? PomodoroEngine())
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(pomodoro: pomodoro)
                .tabItem { Label("Home", systemImage: "sparkles") }
                .tag(AppTab.home)

            TodoListView()
                .tabItem { Label("Tasks", systemImage: "checklist") }
                .tag(AppTab.tasks)

            HabitsView()
                .tabItem { Label("Habits", systemImage: "repeat.circle") }
                .tag(AppTab.habits)

            FocusView(engine: pomodoro, focus: focus)
                .tabItem { Label("Focus", systemImage: "timer") }
                .tag(AppTab.focus)

            LifeHubView(pomodoro: pomodoro)
                .tabItem { Label("Life", systemImage: "square.grid.2x2") }
                .tag(AppTab.life)
        }
        .tint(LPColor.brand)
        .lpScreenBackground()
        .sensoryFeedback(.selection, trigger: selectedTab)
        .onAppear {
            PreferencesStore.applyFocusSettings(to: pomodoro)
        }
        .onOpenURL { url in
            if url == FocusActivityAttributes.deepLink { selectedTab = .focus }
        }
        .onChange(of: focus?.wantsFocusTab ?? false, initial: true) { _, wants in
            guard wants else { return }
            selectedTab = .focus
            focus?.wantsFocusTab = false
        }
        .onChange(of: pomodoro.pendingWorkCompletion, initial: true) { _, pending in
            syncFocusEndPulses(isPending: pending != nil)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                syncFocusEndPulses(isPending: pomodoro.pendingWorkCompletion != nil)
            case .inactive, .background:
                LPHaptics.stopFocusEndPulses()
            @unknown default:
                break
            }
        }
        .overlay {
            if let next = pomodoro.pendingWorkCompletion {
                FocusWorkCompletionOverlay(nextPhase: next) {
                    LPHaptics.stopFocusEndPulses()
                    focus?.cancelWorkEndAlertNotifications()
                    pomodoro.acknowledgeWorkCompletion()
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: pomodoro.pendingWorkCompletion != nil)
    }

    private func syncFocusEndPulses(isPending: Bool) {
        guard isPending else {
            LPHaptics.stopFocusEndPulses()
            return
        }
        LPFocusAlarmSound.startAlarmLoop()
        guard scenePhase == .active else { return }
        LPHaptics.startFocusEndPulses()
    }
}

#Preview {
    MainTabView()
        .modelContainer(LifePocketSchema.previewContainer)
}