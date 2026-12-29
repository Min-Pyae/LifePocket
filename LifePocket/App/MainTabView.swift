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
    @State private var pomodoro = PomodoroEngine()
    @State private var selectedTab: AppTab = .home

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

            FocusView(engine: pomodoro)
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
    }
}

#Preview {
    MainTabView()
        .modelContainer(LifePocketSchema.previewContainer)
}