//
//  HomeView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var todos: [TodoItem]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var focusSessions: [FocusSession]
    @Query(sort: \FinanceEntry.date, order: .reverse) private var finance: [FinanceEntry]

    private var summary: DaySummary {
        DaySummary.make(todos: todos, habits: habits, focusSessions: focusSessions, finance: finance)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    celebrationBanner
                    winCards
                    quickWins
                }
                .padding()
            }
            .lpScreenBackground()
            .navigationTitle("LifePocket")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(LPColor.background, for: .navigationBar)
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
                .foregroundStyle(LPColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var celebrationBanner: some View {
        Group {
            if summary.winScore > 0 {
                HStack(spacing: 10) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(LPColor.coral)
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
            }
        }
    }

    private var winCards: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StatChip(title: "Wins today", value: "\(summary.winScore)", symbol: "trophy.fill", tint: LPColor.coral)
                StatChip(
                    title: "Focus",
                    value: "\(summary.focusMinutes)m",
                    symbol: "brain.head.profile",
                    tint: LPColor.brand
                )
            }
            HStack(spacing: 12) {
                StatChip(
                    title: "Tasks",
                    value: "\(summary.todosDone)/\(max(summary.todosTotal, 1))",
                    symbol: "checkmark.circle.fill",
                    tint: LPColor.tasks
                )
                StatChip(
                    title: "Habits",
                    value: "\(summary.habitsDone)/\(max(summary.habitsTotal, 1))",
                    symbol: "flame.fill",
                    tint: LPColor.habits
                )
            }
        }
    }

    private var quickWins: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Keep going")
                .font(.headline)
                .foregroundStyle(LPColor.textPrimary)
            if habits.isEmpty && todos.filter({ !$0.isCompleted }).isEmpty {
                Text("Add a habit or task to start stacking wins.")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .lpCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(habits.prefix(3)) { habit in
                        HabitQuickRow(habit: habit)
                        if habit.id != habits.prefix(3).last?.id {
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
    let value: String
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(LPColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }
}

private struct HabitQuickRow: View {
    @Environment(\.modelContext) private var context
    let habit: Habit

    var body: some View {
        Button {
            habit.toggle(on: Date())
            try? context.save()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: habit.isDone(on: Date()) ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(LPTheme.habitColor(habit.colorName))
                Text(habit.name)
                    .foregroundStyle(LPColor.textPrimary)
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    HomeView()
        .modelContainer(LifePocketSchema.previewContainer)
}