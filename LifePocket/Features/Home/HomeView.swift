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

    @Query(sort: \TodoItem.sortOrder) private var todos: [TodoItem]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var focusSessions: [FocusSession]
    @Query(sort: \FinanceEntry.date, order: .reverse) private var finance: [FinanceEntry]
    @Query private var meditationSessions: [MeditationSession]
    @Query private var goals: [Goal]
    @Query private var books: [Book]
    @Query private var journalEntries: [JournalEntry]
    @Query private var notes: [Note]
    @Query(sort: \CalendarEvent.startAt) private var events: [CalendarEvent]

    @AppStorage(HomeWidget.storageKey) private var storedWidgets = HomeWidget.encode(HomeWidget.defaults)
    @AppStorage(PreferencesStorageKey.currencyCode) private var currencyCode = PreferencesStore.defaultCurrencyCode
    @AppStorage("lp.reading.yearlyGoal") private var readingGoal = 12
    @State private var editingWidgets = false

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
                    todayEvents
                        .lpStaggeredAppear(index: 2)
                    winCards
                    quickWins
                        .lpStaggeredAppear(index: 9)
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
            .sheet(isPresented: $editingWidgets) { HomeWidgetEditor() }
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
        let widgets = HomeWidget.decode(storedWidgets)
        let summary = summary
        return VStack(spacing: 12) {
            HStack {
                Text("Widgets")
                    .font(.headline)
                    .lpWallpaperText(LPColor.textPrimary)
                Spacer()
                Button {
                    LPHaptics.lightTap()
                    editingWidgets = true
                } label: {
                    Label("Edit", systemImage: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LPColor.brand)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(LPColor.brand.opacity(0.12), in: Capsule())
                        .lpWallpaperBacking(in: Capsule())
                }
                .buttonStyle(.lpPressable)
                .accessibilityLabel("Edit widgets")
            }

            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(Array(stride(from: 0, to: widgets.count, by: 2)), id: \.self) { index in
                    GridRow {
                        chip(widgets[index], index: index, summary: summary)
                        if index + 1 < widgets.count {
                            chip(widgets[index + 1], index: index + 1, summary: summary)
                        } else {
                            Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                        }
                    }
                }
            }
        }
        .animation(LPMotion.spring, value: summary.winScore)
    }

    private func chip(_ widget: HomeWidget, index: Int, summary: DaySummary) -> StatChip {
        var chip = StatChip(title: widget.title, symbol: widget.symbol, tint: widget.color, staggerIndex: index + 2)
        let calendar = Calendar.current
        let now = Date()
        func ratio(_ done: Int, _ total: Int) -> String { total == 0 ? "0" : "\(done)/\(total)" }
        func money(_ amount: Decimal) -> String {
            amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
        }
        let month = FinanceAnalytics.interval(for: .month(containing: now)).map { FinanceAnalytics.entries(finance, in: $0) } ?? []

        switch widget {
        case .wins: chip.numericValue = summary.winScore
        case .focus: chip.durationMinutes = summary.focusMinutes
        case .tasks: chip.textValue = ratio(summary.todosDone, summary.todosTotal)
        case .habits: chip.textValue = ratio(summary.habitsDone, summary.habitsTotal)
        case .inProgress: chip.numericValue = todos.filter { $0.status == .inProgress }.count
        case .streak:
            // A streak is still alive until the end of today.
            let yesterday = calendar.date(byAdding: .day, value: -1, to: now) ?? now
            let best = habits.map { habit -> Int in
                let days = habit.completedDays(calendar: calendar)
                var cursor = calendar.startOfDay(for: habit.isDone(on: now) ? now : yesterday)
                var count = 0
                while days.contains(cursor), let previous = calendar.date(byAdding: .day, value: -1, to: cursor) {
                    count += 1
                    cursor = calendar.startOfDay(for: previous)
                }
                return count
            }.max() ?? 0
            chip.textValue = best == 1 ? "1 day" : "\(best) days"
        case .meditation: chip.durationMinutes = MeditationCalendar.minutes(on: now, sessions: meditationSessions)
        case .goals: chip.numericValue = goals.filter { !$0.isCompleted }.count
        case .reading: chip.numericValue = books.filter { $0.status == .reading }.count
        case .booksFinished:
            let done = books.filter { book in
                guard book.status == .finished, let date = book.finishedAt else { return false }
                return calendar.isDate(date, equalTo: now, toGranularity: .year)
            }.count
            chip.textValue = "\(done)/\(readingGoal)"
        case .spent: chip.textValue = money(FinanceAnalytics.totals(for: month).expense)
        case .balance: chip.textValue = money(FinanceAnalytics.totals(for: month).net)
        case .journal: chip.numericValue = journalEntries.filter { calendar.isDate($0.date, equalTo: now, toGranularity: .month) }.count
        case .notes: chip.numericValue = notes.count
        case .events: chip.numericValue = CalendarEvent.on(now, from: events, calendar: calendar).count
        }
        return chip
    }

    private var todayEvents: some View {
        let upcoming = CalendarEvent.on(Date(), from: events)
        return NavigationLink {
            CalendarView(showsTitle: true)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Today", systemImage: "calendar")
                        .font(.headline)
                        .foregroundStyle(LPColor.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(LPColor.textSecondary)
                }
                if upcoming.isEmpty {
                    Text("Nothing scheduled.")
                        .font(.subheadline)
                        .foregroundStyle(LPColor.textSecondary)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(upcoming.prefix(3))) { event in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(LPTheme.habitColor(event.colorName))
                                    .frame(width: 8, height: 8)
                                Text(event.timeLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(LPColor.textSecondary)
                                    .frame(width: 72, alignment: .leading)
                                Text(event.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(LPColor.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                        }
                        if upcoming.count > 3 {
                            Text("+\(upcoming.count - 3) more")
                                .font(.caption)
                                .foregroundStyle(LPColor.textSecondary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lpCard()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens calendar")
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
                .lineLimit(1)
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
            .lineLimit(1)
            .minimumScaleFactor(0.5)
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