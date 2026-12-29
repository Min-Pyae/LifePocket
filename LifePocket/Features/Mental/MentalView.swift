//
//  MentalView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct MentalView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \MeditationSession.startedAt, order: .reverse) private var sessions: [MeditationSession]

    @AppStorage(PreferencesStorageKey.meditationMinutes) private var meditationMinutes = 10
    @State private var engine = MeditationEngine()
    @State private var month = MentalView.startOfMonth(for: Date())

    private let calendar = Calendar.current
    private let durationPresets = [5, 10, 15, 20, 30]

    private var accent: Color { LPArea.mental.accent }
    private var completedDays: Set<Date> { MeditationCalendar.completedDays(from: sessions, calendar: calendar) }
    private var todayMinutes: Int { MeditationCalendar.minutes(on: Date(), sessions: sessions, calendar: calendar) }
    private var streak: Int { MeditationCalendar.streak(sessions: sessions, calendar: calendar) }

    fileprivate static func startOfMonth(for date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start
            ?? Calendar.current.startOfDay(for: date)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                timerSection
                    .lpStaggeredAppear(index: 0)
                statsRow
                    .lpStaggeredAppear(index: 1)
                MentalCalendarCard(
                    month: $month,
                    completedDays: completedDays,
                    sessions: sessions,
                    accent: accent
                )
                .lpStaggeredAppear(index: 2)
            }
            .frame(maxWidth: 520)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .lpScreenBackground()
        .navigationTitle("Meditation")
        .navigationBarTitleDisplayMode(.inline)
        .lpSkyNavigationBar()
        .lpAreaAccent(.mental)
        .toolbar {
            if month < MentalView.startOfMonth(for: Date()) {
                ToolbarItem(placement: .primaryAction) {
                    Button("Today") {
                        withAnimation(LPMotion.snappy) {
                            month = MentalView.startOfMonth(for: Date())
                        }
                    }
                }
            }
        }
        .onAppear {
            engine.configure(minutes: meditationMinutes)
            wireCompletionHandler()
        }
        .onChange(of: meditationMinutes) { _, minutes in
            engine.configure(minutes: minutes)
        }
    }

    private var timerSection: some View {
        VStack(spacing: 20) {
            LPAreaHeader(area: .mental, subtitle: "Take a quiet moment")

            Picker("Duration", selection: $meditationMinutes) {
                ForEach(durationPresets, id: \.self) { minutes in
                    Text("\(minutes) min").tag(minutes)
                }
            }
            .pickerStyle(.segmented)
            .disabled(engine.isRunning || engine.hasStarted)

            LPFocusTimerRing(
                phaseColor: accent,
                isRunning: engine.isRunning,
                transitionCount: engine.transitionCount,
                displayTime: engine.displayTime,
                status: timerStatus,
                progress: { [engine] in engine.progress(at: $0) }
            )
            .padding(.vertical, 4)

            HStack(spacing: 32) {
                meditationSecondary("Reset", symbol: "arrow.counterclockwise") {
                    engine.reset()
                }
                .disabled(!engine.hasStarted)
                .opacity(engine.hasStarted ? 1 : 0.4)

                Button {
                    LPHaptics.lightTap()
                    if engine.isRunning {
                        engine.pause()
                    } else {
                        engine.start()
                    }
                } label: {
                    Image(systemName: engine.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(LPColor.card)
                        .frame(width: 80, height: 80)
                        .background(accent, in: Circle())
                        .shadow(color: accent.opacity(0.3), radius: 12, y: 6)
                }
                .buttonStyle(MentalControlStyle())
                .accessibilityLabel(engine.isRunning ? "Pause" : (engine.hasStarted ? "Resume" : "Start"))

                Color.clear
                    .frame(width: 80, height: 80)
                    .accessibilityHidden(true)
            }
        }
        .lpCard()
    }

    private var timerStatus: String {
        if engine.isRunning { return "Breathe" }
        return engine.hasStarted ? "Paused" : "Ready"
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statChip(title: "Today", value: "\(todayMinutes)m", symbol: "sun.max.fill")
            statChip(title: "Streak", value: "\(streak)d", symbol: "flame.fill")
            statChip(title: "Sessions", value: "\(sessions.filter(\.completed).count)", symbol: "leaf.fill")
        }
    }

    private func statChip(title: String, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(accent)
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(LPColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    private func meditationSecondary(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            LPHaptics.lightTap()
            action()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(LPColor.textPrimary)
                    .frame(width: 56, height: 56)
                    .background(LPColor.card, in: Circle())
                    .overlay { Circle().strokeBorder(LPColor.cardStroke, lineWidth: 1) }
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(LPColor.textSecondary)
            }
        }
        .buttonStyle(MentalControlStyle())
    }

    private func wireCompletionHandler() {
        engine.onSessionCompleted = { planned, started, ended in
            let session = MeditationSession(plannedMinutes: planned, startedAt: started)
            session.endedAt = ended
            session.completed = true
            context.insert(session)
            try? context.save()
            LPHaptics.success()
        }
    }
}

// MARK: - Calendar

private struct MentalCalendarCard: View {
    @Binding var month: Date
    let completedDays: Set<Date>
    let sessions: [MeditationSession]
    let accent: Color

    private let calendar = Calendar.current

    private var currentMonth: Date {
        MentalView.startOfMonth(for: Date())
    }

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

    var body: some View {
        let days = monthDays
        let doneThisMonth = days.filter { completedDays.contains($0) }.count
        let rows = weeks(for: days)

        return VStack(spacing: 14) {
            HStack {
                monthButton(offset: -1)
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Image(systemName: "brain.head.profile")
                            .foregroundStyle(accent)
                        Text(month.formatted(.dateTime.month(.wide).year()))
                            .foregroundStyle(LPColor.textPrimary)
                    }
                    .font(.headline)
                    Text("\(doneThisMonth) of \(days.count) days · \(monthMinutes)m total")
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                }
                Spacer()
                monthButton(offset: 1)
            }

            HStack {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(LPColor.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(Array(rows.enumerated()), id: \.offset) { _, week in
                HStack(spacing: 6) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                        dayCell(day)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .lpCard()
    }

    private var monthMinutes: Int {
        monthDays.reduce(0) { $0 + MeditationCalendar.minutes(on: $1, sessions: sessions, calendar: calendar) }
    }

    private func weeks(for days: [Date]) -> [[Date?]] {
        let leading = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading) + days.map { Optional($0) }
        while !cells.count.isMultiple(of: 7) { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    @ViewBuilder
    private func dayCell(_ day: Date?) -> some View {
        if let day {
            let done = completedDays.contains(day)
            let minutes = MeditationCalendar.minutes(on: day, sessions: sessions, calendar: calendar)
            let isToday = calendar.isDateInToday(day)

            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(done ? accent.opacity(0.22) : Color.clear)
                        .frame(width: 34, height: 34)
                    if isToday {
                        Circle()
                            .strokeBorder(accent, lineWidth: 2)
                            .frame(width: 34, height: 34)
                    }
                    Text("\(calendar.component(.day, from: day))")
                        .font(.subheadline.weight(done ? .semibold : .regular))
                        .foregroundStyle(done ? accent : LPColor.textPrimary)
                }
                if minutes > 0 {
                    Text("\(minutes)m")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(LPColor.textSecondary)
                } else {
                    Text(" ")
                        .font(.system(size: 9))
                }
            }
            .accessibilityLabel(accessibilityLabel(for: day, done: done, minutes: minutes))
        } else {
            Color.clear.frame(height: 44)
        }
    }

    private func accessibilityLabel(for day: Date, done: Bool, minutes: Int) -> String {
        let date = day.formatted(date: .abbreviated, time: .omitted)
        if done { return "\(date), meditated \(minutes) minutes" }
        return "\(date), no meditation"
    }

    private func monthButton(offset: Int) -> some View {
        Button {
            guard let next = calendar.date(byAdding: .month, value: offset, to: month) else { return }
            withAnimation(LPMotion.snappy) { month = next }
        } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .font(.body.weight(.semibold))
                .foregroundStyle(LPColor.textSecondary)
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
        .disabled(offset > 0 && month >= currentMonth)
        .opacity(offset > 0 && month >= currentMonth ? 0.35 : 1)
    }
}

private struct MentalControlStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

#Preview {
    NavigationStack {
        MentalView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}