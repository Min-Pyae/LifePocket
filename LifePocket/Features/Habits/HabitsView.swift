//
//  HabitsView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct HabitsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @State private var showingAdd = false

    private let calendar = Calendar.current
    private var weekDays: [Date] {
        let start = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if habits.isEmpty {
                    LPEmptyState(
                        symbol: "repeat.circle",
                        title: "Build your rhythm",
                        message: "Track streaks with a simple daily tap.",
                        area: .habits
                    )
                } else {
                    List {
                        Section {
                            ForEach(habits) { habit in
                                HabitCard(habit: habit, weekDays: weekDays)
                                    .listRowBackground(LPColor.card)
                            }
                            .onDelete(perform: delete)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .lpListSurface()
                }
            }
            .lpScreenBackground()
            .navigationTitle("Habits")
            .toolbarBackground(LPColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingAdd) {
                HabitEditorSheet(nextOrder: habits.count)
            }
            .lpAreaAccent(.habits)
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(habits[index])
        }
    }
}

private struct HabitCard: View {
    @Environment(\.modelContext) private var context
    @Bindable var habit: Habit
    let weekDays: [Date]

    private var swatch: Color { LPTheme.habitColor(habit.colorName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: habit.symbol)
                    .foregroundStyle(swatch)
                Text(habit.name)
                    .font(.headline)
                    .foregroundStyle(LPColor.textPrimary)
                Spacer()
                if habit.streakEndingToday() > 0 {
                    Label("\(habit.streakEndingToday())", systemImage: "flame.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LPColor.coral)
                }
            }

            HStack(spacing: 8) {
                ForEach(weekDays, id: \.self) { day in
                    let done = habit.isDone(on: day)
                    let isToday = Calendar.current.isDateInToday(day)
                    Button {
                        habit.toggle(on: day)
                        try? context.save()
                    } label: {
                        VStack(spacing: 4) {
                            Text(day.formatted(.dateTime.weekday(.narrow)))
                                .font(.caption2)
                                .foregroundStyle(LPColor.textSecondary)
                            Circle()
                                .fill(done ? swatch : LPColor.cardStroke.opacity(0.5))
                                .frame(width: 28, height: 28)
                                .overlay {
                                    if done {
                                        Image(systemName: "checkmark")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .overlay {
                                    if isToday {
                                        Circle().stroke(LPColor.habits.opacity(0.5), lineWidth: 2)
                                    }
                                }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

struct HabitEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let nextOrder: Int

    @State private var name = ""
    @State private var symbol = "star.fill"
    @State private var colorName = LPTheme.habitPalette[0]

    private let symbols = ["star.fill", "book.fill", "figure.run", "drop.fill", "leaf.fill", "moon.stars.fill"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Habit name", text: $name)
                Picker("Icon", selection: $symbol) {
                    ForEach(symbols, id: \.self) { s in
                        Label(s, systemImage: s).tag(s)
                    }
                }
                Picker("Color", selection: $colorName) {
                    ForEach(LPTheme.habitPalette, id: \.self) { c in
                        HStack {
                            Circle()
                                .fill(LPTheme.habitColor(c))
                                .frame(width: 12, height: 12)
                            Text(LPTheme.habitDisplayName(c))
                        }
                        .tag(c)
                    }
                }
            }
            .navigationTitle("New Habit")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        context.insert(Habit(name: trimmed, symbol: symbol, colorName: colorName, sortOrder: nextOrder))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .lpAreaAccent(.habits)
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    HabitsView()
        .modelContainer(LifePocketSchema.previewContainer)
}