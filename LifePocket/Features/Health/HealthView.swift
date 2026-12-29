//
//  HealthView.swift
//  LifePocket
//

import Charts
import SwiftUI
import SwiftData

extension HealthMetricKind {
    var color: Color {
        switch self {
        case .water: LPColor.tasks
        case .sleep: LPColor.habits
        case .steps: LPColor.money
        case .mood: LPColor.coral
        }
    }
}

struct HealthView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \HealthMetric.date, order: .reverse) private var metrics: [HealthMetric]

    @State private var period: FinancePeriod = .day
    @State private var anchor = Date()
    @State private var selected: HealthMetricKind = .water
    @State private var sheetKind: HealthMetricKind?
    @State private var showAll = false

    private var scope: FinanceScope { .make(period: period, anchor: anchor) }
    private var interval: DateInterval {
        FinanceAnalytics.interval(for: scope) ?? DateInterval(start: Calendar.current.startOfDay(for: anchor), duration: 86_400)
    }

    private var canStepForward: Bool { interval.end <= Date() }

    /// Log on the day being viewed when looking back at a past day.
    private var defaultLogDate: Date {
        guard period == .day, !Calendar.current.isDateInToday(anchor) else { return Date() }
        return Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: anchor) ?? anchor
    }

    var body: some View {
        let scoped = HealthAnalytics.metrics(metrics, in: interval)
        List {
            Section {
                Picker("Period", selection: $period) {
                    ForEach(FinancePeriod.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .lpWallpaperBacking(in: Capsule())
                .onChange(of: period) { _, _ in anchor = Date() }
                .healthBareRow()

                navigator.healthBareRow()

                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        card(.water, scoped)
                        card(.sleep, scoped)
                    }
                    GridRow {
                        card(.steps, scoped)
                        card(.mood, scoped)
                    }
                }
                .healthBareRow()

                chartCard(scoped).healthBareRow()
            }

            if !scoped.isEmpty {
                LPSection("Log") {
                    ForEach(showAll ? scoped : Array(scoped.prefix(10))) { metric in
                        logRow(metric)
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    context.delete(metric)
                                    try? context.save()
                                }
                                .tint(.red)
                            }
                            .listRowBackground(LPColor.card)
                    }
                    if scoped.count > 10 {
                        Button(showAll ? "Show less" : "Show all \(scoped.count)") {
                            withAnimation { showAll.toggle() }
                        }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(LPColor.card)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(12)
        .contentMargins(.top, 8, for: .scrollContent)
        .lpListSurface()
        .lpScreenBackground()
        .lpPushedTitle("Health")
        .lpSkyNavigationBar()
        .toolbar {
            if canStepForward {
                ToolbarItem(placement: .primaryAction) {
                    Button("Today") { withAnimation(.smooth) { anchor = Date() } }
                }
            }
        }
        .sheet(item: $sheetKind) { kind in
            HealthLogSheet(kind: kind, date: defaultLogDate) { date in
                selected = kind
                if date < interval.start || date >= interval.end { anchor = date }
            }
        }
        .lpAreaAccent(.health)
    }

    private var navigator: some View {
        HStack {
            arrow("chevron.left", label: "Previous \(period.title.lowercased())", by: -1)
            Spacer()
            Text(period == .day && Calendar.current.isDateInToday(anchor) ? "Today" : FinanceAnalytics.periodTitle(scope: scope))
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lpWallpaperText(LPColor.textPrimary)
            Spacer()
            arrow("chevron.right", label: "Next \(period.title.lowercased())", by: 1)
                .disabled(!canStepForward)
                .opacity(canStepForward ? 1 : 0.35)
        }
    }

    private func arrow(_ symbol: String, label: String, by offset: Int) -> some View {
        Button {
            LPHaptics.lightTap()
            withAnimation(.smooth) {
                anchor = min(Date(), FinanceAnalytics.step(scope: scope, offset: offset))
                showAll = false
            }
        } label: {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LPColor.textPrimary)
                .frame(width: 38, height: 38)
                .background(LPColor.card, in: Circle())
                .overlay { Circle().strokeBorder(LPColor.cardStroke, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func card(_ kind: HealthMetricKind, _ scoped: [HealthMetric]) -> some View {
        let value = HealthAnalytics.average(HealthAnalytics.dailyValues(scoped, kind: kind))
        let isSelected = kind == selected
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(kind.label, systemImage: kind.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(kind.color)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button {
                    sheetKind = kind
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(kind.color)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Log \(kind.label.lowercased())")
            }
            Text(value.map(kind.format) ?? "–")
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(LPColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            GoalProgressBar(progress: min(1, (value ?? 0) / kind.dailyGoal), color: kind.color, height: 6)
            Text(caption(kind, hasValue: value != nil))
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
        .overlay {
            RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous)
                .strokeBorder(isSelected ? kind.color : .clear, lineWidth: 2)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            LPHaptics.lightTap()
            withAnimation(.smooth) { selected = kind }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func caption(_ kind: HealthMetricKind, hasValue: Bool) -> String {
        guard hasValue else { return "Nothing logged" }
        if period != .day { return "Daily average" }
        return kind == .mood ? "Out of 5" : "Goal \(kind.number(kind.dailyGoal))"
    }

    private var chartUnit: Calendar.Component {
        switch period {
        case .day: .hour
        case .week, .month: .day
        case .year: .month
        }
    }

    private func chartCard(_ scoped: [HealthMetric]) -> some View {
        let buckets = HealthAnalytics.chartBuckets(scoped, kind: selected, period: period)
        let days = HealthAnalytics.dailyValues(scoped, kind: selected)
        let top = selected == .mood ? 5 : max(period == .day ? 1 : selected.dailyGoal, buckets.map(\.value).max() ?? 0) * 1.1

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(selected.label)
                    .font(.headline)
                    .foregroundStyle(LPColor.textPrimary)
                Text(chartSubtitle)
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }

            if buckets.isEmpty {
                Text("No \(selected.label.lowercased()) logged for this \(period.title.lowercased()).")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Chart {
                    ForEach(buckets) { bucket in
                        BarMark(
                            x: .value("Time", bucket.date, unit: chartUnit),
                            y: .value(selected.label, bucket.value)
                        )
                        .foregroundStyle(selected.color)
                        .cornerRadius(4)
                    }
                    if period != .day && selected != .mood {
                        RuleMark(y: .value("Goal", selected.dailyGoal))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(LPColor.textSecondary)
                    }
                }
                .chartXScale(domain: interval.start...interval.end)
                .chartYScale(domain: 0...top)
                .chartXAxis { xAxis }
                .frame(height: 170)

                if period != .day, let best = days.map(\.value).max() {
                    Divider()
                    HStack {
                        stat("Days logged", "\(days.count)")
                        stat("Best day", selected.format(best))
                        if selected == .steps || selected == .water {
                            stat("Total", selected.number(days.reduce(0) { $0 + $1.value }))
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    private var chartSubtitle: String {
        switch period {
        case .day: "By hour"
        case .week, .month: "By day"
        case .year: "Daily average by month"
        }
    }

    private var xAxis: some AxisContent {
        let (component, count, format): (Calendar.Component, Int, Date.FormatStyle) = switch period {
        case .day: (.hour, 6, .dateTime.hour())
        case .week: (.day, 1, .dateTime.weekday(.narrow))
        case .month: (.day, 7, .dateTime.day())
        case .year: (.month, 2, .dateTime.month(.narrow))
        }
        return AxisMarks(values: .stride(by: component, count: count)) { _ in
            AxisValueLabel(format: format, centered: period == .week || period == .year)
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LPColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func logRow(_ metric: HealthMetric) -> some View {
        HStack(spacing: 12) {
            Image(systemName: metric.kind.symbol)
                .foregroundStyle(metric.kind.color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(metric.kind.label)
                    .foregroundStyle(LPColor.textPrimary)
                Text(metric.date.formatted(date: period == .day ? .omitted : .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }
            Spacer()
            Text(metric.kind.format(metric.value))
                .monospacedDigit()
                .foregroundStyle(LPColor.textSecondary)
        }
    }
}

private extension View {
    func healthBareRow() -> some View {
        listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

private struct HealthLogSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let kind: HealthMetricKind
    let onSave: (Date) -> Void
    @State private var value: Double
    @State private var date: Date

    init(kind: HealthMetricKind, date: Date, onSave: @escaping (Date) -> Void) {
        self.kind = kind
        self.onSave = onSave
        _date = State(initialValue: date)
        let initial: Double = switch kind {
        case .water: 1
        case .sleep: 7
        case .steps: 5_000
        case .mood: 4
        }
        _value = State(initialValue: initial)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 16) {
                        if kind == .mood {
                            moodPicker
                        } else {
                            Text(kind.format(value))
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(kind.color)
                            slider
                            if kind == .steps {
                                HStack(spacing: 8) {
                                    ForEach([2_000, 5_000, 8_000, 10_000], id: \.self) { preset in
                                        Button("\(preset / 1_000)k") {
                                            LPHaptics.lightTap()
                                            value = Double(preset)
                                        }
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(value == Double(preset) ? LPColor.card : kind.color)
                                        .frame(maxWidth: .infinity, minHeight: 34)
                                        .background(value == Double(preset) ? kind.color : kind.color.opacity(0.14), in: Capsule())
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("\(preset) steps")
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                LPDatePicker("Date", selection: $date, in: ...max(Date(), date), displayedComponents: [.date, .hourAndMinute])
            }
            .navigationTitle(kind.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        context.insert(HealthMetric(kind: kind, value: value, date: date))
                        try? context.save()
                        LPHaptics.success()
                        onSave(date)
                        dismiss()
                    }
                }
            }
            .tint(kind.color)
        }
        .presentationDetents([.medium, .large])
    }

    private var range: (bounds: ClosedRange<Double>, step: Double) {
        switch kind {
        case .steps: (100...30_000, 100)
        case .sleep: (0.5...16, 0.5)
        case .water: (1...20, 1)
        case .mood: (1...5, 1)
        }
    }

    private var slider: some View {
        let (bounds, step) = range
        return HStack(spacing: 12) {
            nudge("minus", by: -step)
            // No `step`, which would draw a tick mark for every increment.
            Slider(
                value: Binding(
                    get: { value },
                    set: { value = min(bounds.upperBound, max(bounds.lowerBound, ($0 / step).rounded() * step)) }
                ),
                in: bounds
            )
            .accessibilityLabel(kind.label)
            .accessibilityValue(kind.format(value))
            nudge("plus", by: step)
        }
    }

    private func nudge(_ symbol: String, by delta: Double) -> some View {
        Button {
            value = min(range.bounds.upperBound, max(range.bounds.lowerBound, value + delta))
        } label: {
            Image(systemName: "\(symbol).circle.fill")
                .font(.title2)
                .foregroundStyle(kind.color)
        }
        .buttonStyle(.borderless)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(delta > 0 ? "Increase" : "Decrease")
    }

    private var moodPicker: some View {
        HStack(spacing: 4) {
            ForEach(JournalMood.allCases) { mood in
                let isSelected = Int(value) == mood.rawValue
                Button {
                    LPHaptics.lightTap()
                    withAnimation(LPMotion.snappy) { value = Double(mood.rawValue) }
                } label: {
                    VStack(spacing: 4) {
                        Text(mood.emoji).font(.title)
                        Text(mood.label)
                            .font(.caption2.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? kind.color : LPColor.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(isSelected ? kind.color.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(mood.label)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

#Preview {
    NavigationStack {
        HealthView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}
