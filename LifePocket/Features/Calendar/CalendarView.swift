//
//  CalendarView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct CalendarView: View {
    var showsTitle = false

    @Environment(\.modelContext) private var context
    @Query(sort: \CalendarEvent.startAt) private var events: [CalendarEvent]

    @State private var month = CalendarMonthLayout.startOfMonth(for: Date())
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())
    @State private var showingAdd = false
    @State private var editingEvent: CalendarEvent?

    private let calendar = Calendar.current

    private var currentMonth: Date { CalendarMonthLayout.startOfMonth(for: Date()) }
    private var isCurrentMonth: Bool { calendar.isDate(month, equalTo: currentMonth, toGranularity: .month) }
    private var isTodaySelected: Bool { calendar.isDateInToday(selectedDay) }

    private var dayEvents: [CalendarEvent] {
        CalendarEvent.on(selectedDay, from: events, calendar: calendar)
    }

    private var eventDays: Set<Date> {
        Set(events.flatMap(daysCovered))
    }

    private func daysCovered(_ event: CalendarEvent) -> [Date] {
        if event.isAllDay { return [calendar.startOfDay(for: event.startAt)] }
        var days: [Date] = []
        var cursor = calendar.startOfDay(for: event.startAt)
        let last = calendar.startOfDay(for: max(event.endAt.addingTimeInterval(-1), event.startAt))
        while cursor <= last {
            days.append(cursor)
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return days
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                monthCard
                dayList
            }
            .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground(showsTitle ? .screen : .embedded)
        .modifier(CalendarTitle(showsTitle: showsTitle))
        .lpSkyNavigationBar()
        .toolbar {
            if !isTodaySelected || !isCurrentMonth {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Today") { jumpToToday() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add event")
            }
        }
        .sheet(isPresented: $showingAdd) {
            CalendarEventEditorSheet(event: nil, day: selectedDay)
        }
        .sheet(item: $editingEvent) { event in
            CalendarEventEditorSheet(event: event)
        }
        .lpAreaAccent(.calendar)
    }

    private var monthCard: some View {
        let rows = CalendarMonthLayout.weeks(for: month, calendar: calendar)
        let symbols = CalendarMonthLayout.weekdaySymbols(calendar: calendar)

        return VStack(spacing: 14) {
            HStack {
                monthButton(offset: -1, symbol: "chevron.left", label: "Previous month")
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .foregroundStyle(LPArea.calendar.accent)
                        Text(month.formatted(.dateTime.month(.wide).year()))
                            .foregroundStyle(LPColor.textPrimary)
                    }
                    .font(.headline)
                    Text(monthSubtitle)
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                        .contentTransition(.numericText())
                }
                Spacer()
                monthButton(offset: 1, symbol: "chevron.right", label: "Next month")
            }

            Grid(horizontalSpacing: 4, verticalSpacing: 8) {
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
                                dayCell(day)
                            } else {
                                Color.clear
                                    .gridCellUnsizedAxes([.horizontal, .vertical])
                            }
                        }
                    }
                }
            }
        }
        .lpCard()
        .lpStaggeredAppear(index: 0)
    }

    private var monthSubtitle: String {
        let count = events.filter {
            calendar.isDate($0.startAt, equalTo: month, toGranularity: .month)
        }.count
        if count == 0 { return "No events this month" }
        return "\(count) event\(count == 1 ? "" : "s")"
    }

    private func monthButton(offset: Int, symbol: String, label: String) -> some View {
        Button {
            guard let next = calendar.date(byAdding: .month, value: offset, to: month) else { return }
            withAnimation(LPMotion.snappy) {
                month = CalendarMonthLayout.startOfMonth(for: next, calendar: calendar)
                if !calendar.isDate(selectedDay, equalTo: month, toGranularity: .month) {
                    if calendar.isDate(Date(), equalTo: month, toGranularity: .month) {
                        selectedDay = calendar.startOfDay(for: Date())
                    } else {
                        selectedDay = month
                    }
                }
            }
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(LPArea.calendar.accent)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(day)
        let hasEvents = eventDays.contains(day)
        let accent = LPArea.calendar.accent

        return Button {
            LPHaptics.lightTap()
            withAnimation(LPMotion.snappy) { selectedDay = day }
        } label: {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.subheadline.weight(isSelected || isToday ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? LPColor.card : LPColor.textPrimary)
                    .frame(width: 34, height: 34)
                    .background {
                        Circle().fill(isSelected ? accent : Color.clear)
                    }
                    .overlay {
                        if isToday && !isSelected {
                            Circle().strokeBorder(accent, lineWidth: 2)
                        }
                    }
                Circle()
                    .fill(hasEvents ? (isSelected ? accent.opacity(0.45) : accent) : Color.clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(isSelected ? "Selected" : (hasEvents ? "Has events" : "No events"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var dayList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedDay.formatted(date: .complete, time: .omitted))
                    .font(.headline)
                    .lpWallpaperText(LPColor.textPrimary)
                Spacer()
                Button {
                    showingAdd = true
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LPArea.calendar.accent)
                }
                .buttonStyle(.lpPressable)
            }

            if dayEvents.isEmpty {
                Text("Nothing scheduled.")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lpCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(dayEvents.enumerated()), id: \.element.id) { index, event in
                        Button {
                            editingEvent = event
                        } label: {
                            CalendarEventRow(event: event)
                        }
                        .buttonStyle(.plain)
                        if index < dayEvents.count - 1 {
                            Divider().padding(.leading, 52)
                        }
                    }
                }
                .lpCard()
            }
        }
        .lpStaggeredAppear(index: 1)
    }

    private func jumpToToday() {
        withAnimation(LPMotion.snappy) {
            month = currentMonth
            selectedDay = calendar.startOfDay(for: Date())
        }
    }
}

struct CalendarEventRow: View {
    let event: CalendarEvent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(LPTheme.habitColor(event.colorName))
                .frame(width: 4, height: 40)
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(LPColor.textPrimary)
                HStack(spacing: 8) {
                    Label(event.timeLabel, systemImage: event.kind.symbol)
                    if !event.location.isEmpty {
                        Text(event.location)
                    }
                }
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

private struct CalendarTitle: ViewModifier {
    let showsTitle: Bool

    func body(content: Content) -> some View {
        if showsTitle {
            content.lpPushedTitle("Calendar")
        } else {
            content
        }
    }
}

#Preview {
    NavigationStack {
        CalendarView(showsTitle: true)
    }
    .modelContainer(LifePocketSchema.previewContainer)
}
