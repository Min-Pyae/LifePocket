//
//  HabitDetailView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

/// Monthly calendar and streak stats for a single habit.
struct HabitDetailView: View {
    @Environment(\.modelContext) private var context
    let habit: Habit

    @State private var month = HabitDetailView.startOfMonth(for: Date())

    private let calendar = Calendar.current
    private var swatch: Color { LPTheme.habitColor(habit.colorName) }
    private var today: Date { calendar.startOfDay(for: Date()) }
    private var currentMonth: Date { Self.startOfMonth(for: Date()) }
    private var isCurrentMonth: Bool { month >= currentMonth }

    private static func startOfMonth(for date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? Calendar.current.startOfDay(for: date)
    }

    var body: some View {
        let completed = habit.completedDays(calendar: calendar)
        let days = monthDays
        let doneThisMonth = days.filter { completed.contains($0) }.count

        ScrollView {
            VStack(spacing: 16) {
                calendarCard(days: days, completed: completed, doneThisMonth: doneThisMonth)
                    .lpStaggeredAppear(index: 0)
                stats(total: completed.count)
                    .lpStaggeredAppear(index: 1)
            }
            .frame(maxWidth: 520)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .lpScreenBackground()
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .lpSkyNavigationBar()
        .toolbar {
            if !isCurrentMonth {
                ToolbarItem(placement: .primaryAction) {
                    Button("Today") {
                        withAnimation(LPMotion.snappy) { month = currentMonth }
                    }
                }
            }
        }
        .lpAreaAccent(.habits)
    }

    // MARK: Calendar

    private var monthDays: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        return range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: month).map { calendar.startOfDay(for: $0) }
        }
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...] + symbols[..<shift])
    }

    /// Month laid out in weeks, with `nil` for cells outside the month.
    private func weeks(for days: [Date]) -> [[Date?]] {
        let leading = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading) + days.map { Optional($0) }
        while !cells.count.isMultiple(of: 7) { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    private func calendarCard(days: [Date], completed: Set<Date>, doneThisMonth: Int) -> some View {
        let rows = weeks(for: days)
        let symbols = weekdaySymbols

        return VStack(spacing: 14) {
            HStack {
                monthButton(offset: -1, symbol: "chevron.left", label: "Previous month")
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Image(systemName: habit.symbol)
                            .foregroundStyle(swatch)
                        Text(month.formatted(.dateTime.month(.wide).year()))
                            .foregroundStyle(LPColor.textPrimary)
                    }
                    .font(.headline)
                    Text("\(doneThisMonth) of \(days.count) days done")
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                        .contentTransition(.numericText())
                }
                Spacer()
                monthButton(offset: 1, symbol: "chevron.right", label: "Next month")
                    .disabled(isCurrentMonth)
                    .opacity(isCurrentMonth ? 0.3 : 1)
            }

            Grid(horizontalSpacing: 4, verticalSpacing: 6) {
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        Text(symbols[column])
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(LPColor.textSecondary)
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                    }
                }
                ForEach(rows.indices, id: \.self) { row in
                    GridRow {
                        ForEach(0..<7, id: \.self) { column in
                            if let day = rows[row][column] {
                                dayCell(day, done: completed.contains(day))
                            } else {
                                Color.clear
                                    .gridCellUnsizedAxes([.horizontal, .vertical])
                            }
                        }
                    }
                }
            }

            Text("Tap a day to mark or unmark it.")
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
        }
        .lpCard()
    }

    private func monthButton(offset: Int, symbol: String, label: String) -> some View {
        Button {
            guard let next = calendar.date(byAdding: .month, value: offset, to: month) else { return }
            withAnimation(LPMotion.snappy) { month = Self.startOfMonth(for: next) }
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(swatch)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func dayCell(_ day: Date, done: Bool) -> some View {
        let isToday = day == today
        // Future days can't be marked, but one marked from the week strip can still be cleared.
        let isLocked = day > today && !done

        return Button {
            withAnimation(LPMotion.snappy) {
                habit.toggle(on: day, calendar: calendar)
            }
            if !done { LPHaptics.lightTap() }
            try? context.save()
        } label: {
            Circle()
                .fill(done ? swatch : (isLocked ? Color.clear : LPColor.cardStroke.opacity(0.35)))
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 44)
                .overlay {
                    Text("\(calendar.component(.day, from: day))")
                        .font(.subheadline.weight(done || isToday ? .semibold : .regular))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(done ? LPColor.card : (isLocked ? LPColor.textSecondary.opacity(0.45) : LPColor.textPrimary))
                }
                .overlay {
                    if isToday {
                        Circle().strokeBorder(swatch, lineWidth: 2)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.lpPressable)
        .disabled(isLocked)
        .frame(maxWidth: .infinity)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(done ? "Done" : "Not done")
    }

    // MARK: Stats

    private func stats(total: Int) -> some View {
        VStack(spacing: 12) {
            stat(value: habit.streakEndingToday(calendar: calendar), title: "Current streak", symbol: "flame.fill", tint: LPColor.coral)
            Divider()
            stat(value: habit.longestStreak(calendar: calendar), title: "Best streak", symbol: "trophy.fill", tint: swatch)
            Divider()
            stat(value: total, title: "Total days", symbol: "checkmark.circle.fill", tint: swatch)
        }
        .lpCard()
    }

    private func stat(value: Int, title: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .foregroundStyle(LPColor.textPrimary)
            Spacer(minLength: 8)
            Text(value == 1 ? "1 day" : "\(value) days")
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(LPColor.textPrimary)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let container = LifePocketSchema.previewContainer
    let habit = Habit(name: "Morning stretch", symbol: "figure.flexibility", colorName: "violet")
    container.mainContext.insert(habit)
    for offset in [0, 1, 2, 4, 7, 8, 9, 10, 15] {
        if let day = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) {
            habit.toggle(on: day)
        }
    }
    return NavigationStack {
        HabitDetailView(habit: habit)
    }
    .modelContainer(container)
}
