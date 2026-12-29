//
//  MainTabView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    @State private var pomodoro = PomodoroEngine()

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "sparkles") }

            TodoListView()
                .tabItem { Label("Tasks", systemImage: "checklist") }

            HabitsView()
                .tabItem { Label("Habits", systemImage: "repeat.circle") }

            FocusView(engine: pomodoro)
                .tabItem { Label("Focus", systemImage: "timer") }

            LifeHubView()
                .tabItem { Label("Life", systemImage: "square.grid.2x2") }
        }
        .tint(LPColor.brand)
        .lpScreenBackground()
    }
}

#Preview {
    MainTabView()
        .modelContainer(LifePocketSchema.previewContainer)
}