//
//  HomeView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Bindable var pomodoro: PomodoroEngine
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(PreferencesStorageKey.appearanceMode) private var appearanceRaw = LPAppearanceMode.initial.rawValue

    @Query(sort: \TodoItem.createdAt, order: .reverse) private var todos: [TodoItem]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var focusSessions: [FocusSession]
    @Query(sort: \FinanceEntry.date, order: .reverse) private var finance: [FinanceEntry]

    private var summary: DaySummary {
        DaySummary.make(
            todos: todos,
            habits: habits,
            focusSessions: focusSessions,
            finance: finance
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                        .lpStaggeredAppear(index: 0)
                    celebrationBanner
                        .lpStaggeredAppear(index: 1)
                    winCards
                    quickWins
                        .lpStaggeredAppear(index: 7)
                }
                .padding()
                .animation(LPMotion.spring, value: summary.winScore)
            }
            .lpScreenBackground()
            .navigationTitle("Life Pocket")
            .toolbarTitleDisplayMode(.inlineLarge)
            .lpSkyNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        LPHaptics.lightTap()
                        let next: LPAppearanceMode = colorScheme == .dark ? .light : .dark
                        appearanceRaw = next.rawValue
                    } label: {
                        Image(systemName: colorScheme == .dark ? "sun.max" : "moon")
                            .lpWallpaperText(LPColor.textSecondary)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.lpPressable)
                    .accessibilityLabel(colorScheme == .dark ? "Switch to light mode" : "Switch to dark mode")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView(engine: pomodoro)
                    } label: {
                        Image(systemName: "gearshape")
                            .lpWallpaperText(LPColor.textSecondary)
                    }
                    .buttonStyle(.lpPressable)
                }
            }
            .lpAreaAccent(.home)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(greeting)
                .font(.title2.weight(.semibold))
                .foregroundStyle(LPColor.textPrimary)
            Text("Your daily wins in one place.")
                .font(.subheadline)
                .lpWallpaperText(LPColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpOnWallpaper()
    }

    @ViewBuilder
    private var celebrationBanner: some View {
        if summary.winScore > 0 {
            HStack(spacing: 10) {
                Image(systemName: "star.fill")
                    .foregroundStyle(LPColor.coral)
                    .symbolEffect(.pulse, options: .repeating.speed(0.35), value: summary.winScore)
                Text("You’ve stacked \(summary.winScore) win\(summary.winScore == 1 ? "" : "s") today.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(LPColor.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lpCard()
            .overlay {
                RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous)
                    .strokeBorder(LPColor.coral.opacity(0.35), lineWidth: 1)
            }
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var winCards: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StatChip(
                    title: "Wins today",
                    numericValue: summary.winScore,
                    symbol: "trophy.fill",
                    tint: LPColor.coral,
                    staggerIndex: 2
                )
                StatChip(
                    title: "Focus",
                    durationMinutes: summary.focusMinutes,
                    symbol: "brain.head.profile",
                    tint: LPColor.brand,
                    staggerIndex: 3
                )
            }
            HStack(spacing: 12) {
                StatChip(
                    title: "Tasks",
                    textValue: summary.todosTotal == 0 ? "0" : "\(summary.todosDone)/\(summary.todosTotal)",
                    symbol: "checkmark.circle.fill",
                    tint: LPColor.tasks,
                    staggerIndex: 4
                )
                StatChip(
                    title: "Habits",
                    textValue: summary.habitsTotal == 0 ? "0" : "\(summary.habitsDone)/\(summary.habitsTotal)",
                    symbol: "flame.fill",
                    tint: LPColor.habits,
                    staggerIndex: 5
                )
            }
        }
        .animation(LPMotion.spring, value: summary.winScore)
    }

    private var quickWins: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Keep going")
                .font(.headline)
                .lpWallpaperText(LPColor.textPrimary)
            if habits.isEmpty && todos.filter({ !$0.isCompleted }).isEmpty {
                Text("Add a habit or task to start stacking wins.")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lpCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(habits.prefix(3).enumerated()), id: \.element.id) { index, habit in
                        HabitQuickRow(habit: habit)
                        if index < min(habits.count, 3) - 1 {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .lpCard()
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Good night"
        }
    }
}

private struct StatChip: View {
    let title: String
    var numericValue: Int?
    var textValue: String?
    var durationMinutes: Int?
    let symbol: String
    let tint: Color
    let staggerIndex: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(tint)
            Group {
                if let numericValue {
                    Text("\(numericValue)")
                        .contentTransition(.numericText())
                } else if let textValue {
                    Text(textValue)
                } else if let durationMinutes {
                    let hours = durationMinutes / 60
                    let minutes = durationMinutes % 60
                    let minutesText = durationPart(minutes, unit: "min")
                    (hours > 0 ? durationPart(hours, unit: "hr") + Text(" ") + minutesText : minutesText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .accessibilityLabel(hours > 0 ? "\(hours) hours \(minutes) minutes" : "\(minutes) minutes")
                }
            }
            .font(.title2.weight(.bold))
            .foregroundStyle(LPColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
        .lpStaggeredAppear(index: staggerIndex)
    }

    /// A prominent number followed by a smaller, quieter unit.
    private func durationPart(_ value: Int, unit: String) -> Text {
        Text(verbatim: "\(value)")
            + Text(verbatim: "\u{2009}\(unit)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(LPColor.textSecondary)
    }
}

private struct HabitQuickRow: View {
    @Environment(\.modelContext) private var context
    let habit: Habit

    var body: some View {
        Button {
            withAnimation(LPMotion.snappy) {
                habit.toggle(on: Date())
            }
            LPHaptics.lightTap()
            try? context.save()
        } label: {
            HStack(spacing: 12) {
                LPAnimatedCheckmark(
                    isOn: habit.isDone(on: Date()),
                    tint: LPTheme.habitColor(habit.colorName)
                )
                Text(habit.name)
                    .foregroundStyle(LPColor.textPrimary)
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.lpPressable)
    }
}

#Preview {
    HomeView(pomodoro: PomodoroEngine())
        .modelContainer(LifePocketSchema.previewContainer)
}