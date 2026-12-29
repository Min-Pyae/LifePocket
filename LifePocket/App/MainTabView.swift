//
//  MainTabView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

private enum AppTab: Hashable {
    case home, plan, capture, money, life
}

struct MainTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var pomodoro: PomodoroEngine
    @State private var selectedTab: AppTab = .home
    @State private var meditation: MeditationEngine
    @State private var showingFocus = false
    @State private var showingMeditation = false
    private let focus: FocusTimerCoordinator?

    init(focus: FocusTimerCoordinator? = nil) {
        self.focus = focus
        _pomodoro = State(initialValue: focus?.engine ?? PomodoroEngine())
        _meditation = State(initialValue: focus?.meditation ?? MeditationEngine())
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(pomodoro: pomodoro)
                .tabItem { Label("Home", systemImage: "sparkles") }
                .tag(AppTab.home)

            CombinedTabView(title: "Plan", pages: [
                CombinedTabPage("Tasks", symbol: "checklist", area: .tasks) { TodoListView() },
                CombinedTabPage("Habits", symbol: "repeat.circle", area: .habits) { HabitsView() },
            ])
            .environment(\.focusLauncher, FocusLauncher(engine: pomodoro) { showingFocus = true })
            .tabItem { Label("Plan", systemImage: "checklist") }
            .tag(AppTab.plan)

            CombinedTabView(title: "Capture", pages: [
                CombinedTabPage("Journal", symbol: "book.closed", area: .journal) { JournalView() },
                CombinedTabPage("Notes", symbol: "note.text", area: .notes) { NotesView() },
            ])
            .tabItem { Label("Capture", systemImage: "square.and.pencil") }
            .tag(AppTab.capture)

            NavigationStack { FinanceView() }
                .tabItem { Label("Finance", systemImage: "dollarsign.circle") }
                .tag(AppTab.money)

            LifeHubView(meditation: meditation, showingMeditation: $showingMeditation)
                .tabItem { Label("Growth", systemImage: "leaf") }
                .tag(AppTab.life)
        }
        .tint(LPColor.brand)
        .lpScreenBackground(.plain)
        .sensoryFeedback(.selection, trigger: selectedTab)
        .onAppear {
            PreferencesStore.applyFocusSettings(to: pomodoro)
        }
        .onOpenURL { url in
            if url == FocusActivityAttributes.deepLink { showingFocus = true }
            if url == FocusActivityAttributes.meditationDeepLink { openMeditation() }
        }
        .onChange(of: focus?.wantsFocusTab ?? false, initial: true) { _, wants in
            guard wants else { return }
            showingFocus = true
            focus?.wantsFocusTab = false
        }
        .onChange(of: focus?.wantsMeditation ?? false, initial: true) { _, wants in
            guard wants else { return }
            openMeditation()
            focus?.wantsMeditation = false
        }
        .onChange(of: hasPendingEnd, initial: true) { _, pending in
            syncFocusEndPulses(isPending: pending)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                syncFocusEndPulses(isPending: hasPendingEnd)
            case .inactive, .background:
                LPHaptics.stopFocusEndPulses()
            @unknown default:
                break
            }
        }
        .overlay {
            if !showingFocus { completionOverlay }
        }
        .animation(.easeOut(duration: 0.25), value: hasPendingEnd)
        .fullScreenCover(isPresented: $showingFocus) {
            FocusView(engine: pomodoro, focus: focus)
                .overlay { completionOverlay }
                .animation(.easeOut(duration: 0.25), value: hasPendingEnd)
        }
    }

    @ViewBuilder
    private var completionOverlay: some View {
        if let next = pomodoro.pendingWorkCompletion {
            FocusWorkCompletionOverlay(nextPhase: next) {
                LPHaptics.stopFocusEndPulses()
                focus?.cancelWorkEndAlertNotifications()
                pomodoro.acknowledgeWorkCompletion()
            }
            .transition(.opacity)
        } else if let minutes = meditation.pendingCompletion {
            FocusWorkCompletionOverlay(meditationMinutes: minutes) {
                LPHaptics.stopFocusEndPulses()
                meditation.acknowledgeCompletion()
            }
            .transition(.opacity)
        }
    }

    private var hasPendingEnd: Bool {
        pomodoro.pendingWorkCompletion != nil || meditation.pendingCompletion != nil
    }

    private func openMeditation() {
        showingFocus = false
        selectedTab = .life
        showingMeditation = true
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