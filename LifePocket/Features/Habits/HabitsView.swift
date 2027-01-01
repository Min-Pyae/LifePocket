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
    @State private var selectedHabit: Habit?
    @State private var listEditMode: EditMode = .inactive

    private let calendar = Calendar.current
    private var weekDays: [Date] {
        let start = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var isListEditing: Bool { listEditMode == .active }
    private var showHabitsList: Bool { !habits.isEmpty }

    private var habitsList: some View {
        List {
            Section {
                ForEach(Array(habits.enumerated()), id: \.element.id) { index, habit in
                    HabitCard(habit: habit, weekDays: weekDays) {
                        guard !isListEditing else { return }
                        selectedHabit = habit
                    }
                    .lpStaggeredAppear(index: index)
                    .listRowBackground(LPColor.card)
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
    }

    var body: some View {
        ZStack {
            habitsList
                .opacity(showHabitsList ? 1 : 0)
                .allowsHitTesting(showHabitsList)
                .accessibilityHidden(!showHabitsList)

            if habits.isEmpty {
                LPEmptyState(
                    symbol: "repeat.circle",
                    title: "Build your rhythm",
                    message: "Track streaks with a simple daily tap.",
                    area: .habits
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground(.embedded)
        .navigationDestination(item: $selectedHabit) { habit in
            HabitDetailView(habit: habit)
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !habits.isEmpty {
                    LPListEditToolbarButton()
                }
                Button { showingAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add habit")
            }
        }
        .sheet(isPresented: $showingAdd) {
            HabitEditorSheet(nextOrder: habits.count)
        }
        .environment(\.editMode, $listEditMode)
        .lpAreaAccent(.habits)
    }

    private func delete(at offsets: IndexSet) {
        listEditMode = .inactive

        var remaining = habits
        for index in offsets.sorted(by: >) {
            context.delete(remaining[index])
            remaining.remove(at: index)
        }
        for (index, habit) in remaining.enumerated() {
            habit.sortOrder = index
        }
        try? context.save()
    }

    private func move(from source: IndexSet, to destination: Int) {
        LPItemOrdering.applyMove(to: habits, fromOffsets: source, toOffset: destination, order: \.sortOrder)
        try? context.save()
    }
}

private struct HabitCard: View {
    @Environment(\.modelContext) private var context
    @Bindable var habit: Habit
    let weekDays: [Date]
    let onOpen: () -> Void

    private var swatch: Color { LPTheme.habitColor(habit.colorName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onOpen) {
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
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LPColor.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows this habit's calendar")

            HStack(spacing: 8) {
                ForEach(weekDays, id: \.self) { day in
                    let done = habit.isDone(on: day)
                    let isToday = Calendar.current.isDateInToday(day)
                    let isFuture = !isToday && day > Date()
                    VStack(spacing: 4) {
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2)
                            .foregroundStyle(LPColor.textSecondary)
                        LPHabitDayDot(done: done, isToday: isToday, color: swatch, isLocked: isFuture) {
                            guard !isFuture else { return }
                            withAnimation(LPMotion.snappy) {
                                habit.toggle(on: day)
                            }
                            if habit.isDone(on: day) { LPHaptics.lightTap() }
                            try? context.save()
                        }
                        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
                        .accessibilityValue(done ? "Done" : "Not done")
                    }
                    .grayscale(isFuture ? 1 : 0)
                    .opacity(isFuture ? 0.5 : 1)
                    .overlay {
                        if isFuture {
                            // Swallow taps so a locked day doesn't open the calendar.
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture {}
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // Opens the calendar from the empty parts of the card without intercepting the day dots.
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)
                .accessibilityHidden(true)
        }
    }
}

struct HabitEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let nextOrder: Int

    @State private var name = ""
    @State private var symbol = "star.fill"
    @State private var colorName = LPTheme.habitPalette[0]

    private var selectedColor: Color { LPTheme.habitColor(colorName) }

    private let icons: [(name: String, symbol: String)] = [
        ("Star", "star.fill"),
        ("Read", "book.fill"),
        ("Run", "figure.run"),
        ("Walk", "figure.walk"),
        ("Workout", "dumbbell.fill"),
        ("Stretch", "figure.flexibility"),
        ("Cycle", "bicycle"),
        ("Swim", "figure.pool.swim"),
        ("Meditate", "figure.mind.and.body"),
        ("Water", "drop.fill"),
        ("Food", "fork.knife"),
        ("Fruit", "carrot.fill"),
        ("Coffee", "cup.and.saucer.fill"),
        ("Medicine", "pills.fill"),
        ("Health", "heart.fill"),
        ("Sleep", "moon.stars.fill"),
        ("Bed", "bed.double.fill"),
        ("Morning", "sun.max.fill"),
        ("Nature", "leaf.fill"),
        ("Study", "graduationcap.fill"),
        ("Write", "pencil"),
        ("Journal", "note.text"),
        ("Code", "chevron.left.forwardslash.chevron.right"),
        ("Work", "briefcase.fill"),
        ("Music", "music.note"),
        ("Art", "paintpalette.fill"),
        ("Language", "globe"),
        ("Money", "banknote.fill"),
        ("Clean", "sparkles"),
        ("Home", "house.fill"),
        ("Friends", "person.2.fill"),
        ("Pet", "pawprint.fill"),
        ("No phone", "iphone.slash"),
        ("Timer", "timer"),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: symbol)
                            .foregroundStyle(selectedColor)
                            .frame(width: 36, height: 36)
                            .background(selectedColor.opacity(0.15), in: Circle())
                            .accessibilityHidden(true)
                        TextField("Habit name", text: $name)
                    }
                    Picker("Icon", selection: $symbol) {
                        ForEach(icons, id: \.symbol) { icon in
                            Label(icon.name, systemImage: icon.symbol).tag(icon.symbol)
                        }
                    }
                }

                Section("Color") {
                    HStack(spacing: 0) {
                        ForEach(LPTheme.habitPalette, id: \.self) { c in
                            colorDot(c)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .animation(LPMotion.snappy, value: colorName)
            .navigationTitle("New Habit")
            .navigationBarTitleDisplayMode(.inline)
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
            .tint(selectedColor)
        }
        .presentationDetents([.medium, .large])
    }

    private func colorDot(_ c: String) -> some View {
        let color = LPTheme.habitColor(c)
        let isSelected = c == colorName

        return Button {
            colorName = c
            LPHaptics.lightTap()
        } label: {
            Circle()
                .fill(color)
                .frame(width: 28, height: 28)
                .overlay {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }
                }
                .padding(4)
                .overlay {
                    Circle().strokeBorder(isSelected ? color : .clear, lineWidth: 2)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LPTheme.habitDisplayName(c))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    NavigationStack { HabitsView() }
        .modelContainer(LifePocketSchema.previewContainer)
}