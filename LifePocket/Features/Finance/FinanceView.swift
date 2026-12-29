//
//  FinanceView.swift
//  LifePocket
//

import Charts
import SwiftUI
import SwiftData

struct FinanceView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FinanceEntry.date, order: .reverse) private var entries: [FinanceEntry]
    @AppStorage(PreferencesStorageKey.currencyCode) private var currencyCode = PreferencesStore.defaultCurrencyCode

    @State private var period: FinancePeriod = .month
    @State private var anchor = Date()
    @State private var showingAdd = false
    @State private var editingEntry: FinanceEntry?
    @State private var categoryChartStyle: FinanceCategoryChartStyle = .bars
    @State private var selectedCategory: String?
    @State private var showingCurrencyPicker = false

    private var scope: FinanceScope { .make(period: period, anchor: anchor) }
    private var interval: DateInterval? { FinanceAnalytics.interval(for: scope) }
    private var scopedEntries: [FinanceEntry] {
        guard let interval else { return [] }
        return FinanceAnalytics.entries(entries, in: interval)
    }
    private var totals: FinanceTotals { FinanceAnalytics.totals(for: scopedEntries) }

    var body: some View {
        Group {
            if entries.isEmpty {
                LPEmptyState(
                    symbol: "dollarsign.circle",
                    title: "No transactions",
                    message: "Log spending and income to see charts by day, week, month, and year.",
                    area: .money
                )
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        periodPicker
                        periodNavigator
                        summaryRow
                        flowChartCard
                        categoryChartCard
                        transactionsCard
                    }
                    .padding()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground()
        .navigationTitle("Finance")
        .lpSkyNavigationBar()
        .toolbar {
            ToolbarItem(placement: .secondaryAction) {
                Button {
                    showingCurrencyPicker = true
                } label: {
                    Label(currencyCode, systemImage: "dollarsign.circle")
                        .labelStyle(.titleAndIcon)
                }
                .accessibilityLabel("Change currency, \(currencyCode)")
            }
            ToolbarItem(placement: .primaryAction) {
                Button { showingAdd = true } label: { Image(systemName: "plus") }
            }
            if !Calendar.current.isDateInToday(anchor) && period != .year {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Today") { anchor = Date() }
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            FinanceEditorSheet()
        }
        .sheet(item: $editingEntry) { entry in
            FinanceEditorSheet(entry: entry)
        }
        .sheet(isPresented: $showingCurrencyPicker) {
            NavigationStack {
                CurrencyPickerView(selection: $currencyCode)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingCurrencyPicker = false }
                        }
                    }
            }
            .lpAreaAccent(.money)
        }
        .lpAreaAccent(.money)
    }

    private var periodPicker: some View {
        Picker("Period", selection: $period) {
            ForEach(FinancePeriod.allCases) { tab in
                Text(tab.title).tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .onChange(of: period) { _, _ in anchor = Date() }
    }

    private var periodNavigator: some View {
        HStack {
            Button {
                anchor = FinanceAnalytics.step(scope: scope, offset: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(FinanceAnalytics.periodTitle(scope: scope))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LPColor.textPrimary)
                .multilineTextAlignment(.center)

            Spacer()

            Button {
                anchor = FinanceAnalytics.step(scope: scope, offset: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .disabled(!FinanceAnalytics.canStepForward(scope: scope))
            .opacity(FinanceAnalytics.canStepForward(scope: scope) ? 1 : 0.35)
        }
        .foregroundStyle(LPColor.textSecondary)
    }

    private var summaryRow: some View {
        HStack(spacing: 10) {
            summaryCard(title: "Income", amount: totals.income, tint: LPColor.money)
            summaryCard(title: "Spent", amount: totals.expense, tint: LPColor.coral)
            summaryCard(title: "Net", amount: totals.net, tint: totals.net >= 0 ? LPColor.money : LPColor.coral)
        }
    }

    private func summaryCard(title: String, amount: Decimal, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
            Text(amount, format: .currency(code: currencyCode))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tint)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    @ViewBuilder
    private var flowChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(chartTitle)
                .font(.headline)
                .foregroundStyle(LPColor.textPrimary)

            if period == .year, let interval {
                FinanceYearChart(
                    buckets: FinanceAnalytics.monthlyBuckets(entries: entries, in: interval),
                    currencyCode: currencyCode
                )
            } else if let interval {
                FinanceDailyFlowChart(
                    buckets: FinanceAnalytics.dailyBuckets(entries: entries, in: interval),
                    compact: period == .month,
                    currencyCode: currencyCode
                )
            }
        }
        .lpCard()
    }

    private var chartTitle: String {
        switch period {
        case .day: "Today’s flow"
        case .week: "Daily flow"
        case .month: "Daily flow"
        case .year: "Monthly flow"
        }
    }

    @ViewBuilder
    private var categoryChartCard: some View {
        let categories = FinanceAnalytics.expenseCategories(for: scopedEntries)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Spending by category")
                    .font(.headline)
                    .foregroundStyle(LPColor.textPrimary)
                Spacer()
                if !categories.isEmpty {
                    Picker("Chart", selection: $categoryChartStyle) {
                        ForEach(FinanceCategoryChartStyle.allCases) { style in
                            Image(systemName: style.symbol).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 88)
                    .onChange(of: categoryChartStyle) { _, _ in
                        selectedCategory = nil
                    }
                }
            }

            if categories.isEmpty {
                Text("No expenses in this period.")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
            } else {
                switch categoryChartStyle {
                case .bars:
                    FinanceCategoryBarChart(categories: categories, currencyCode: currencyCode)
                case .pie:
                    FinanceCategoryPieChart(
                        categories: categories,
                        currencyCode: currencyCode,
                        selection: $selectedCategory
                    )
                }
            }
        }
        .lpCard()
    }

    private var transactionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Transactions")
                .font(.headline)
                .foregroundStyle(LPColor.textPrimary)

            if scopedEntries.isEmpty {
                Text("Nothing logged for this period.")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
            } else {
                let sorted = scopedEntries.sorted { $0.date > $1.date }
                ForEach(Array(sorted.enumerated()), id: \.element.persistentModelID) { index, entry in
                    FinanceRow(entry: entry, currencyCode: currencyCode) {
                        editingEntry = entry
                    }
                    if index < sorted.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .lpCard()
    }
}

// MARK: - Charts

private enum FinanceCategoryChartStyle: String, CaseIterable, Identifiable {
    case bars
    case pie

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .bars: "chart.bar.fill"
        case .pie: "chart.pie.fill"
        }
    }
}

private enum FinanceCategoryColors {
    static let palette: [Color] = [
        LPColor.coral,
        LPColor.money,
        LPColor.brand,
        LPColor.habits,
        LPColor.tasks,
        LPColor.health,
        LPColor.notes,
    ]

    static func color(for category: String, in categories: [FinanceCategoryTotal]) -> Color {
        let index = categories.firstIndex(where: { $0.category == category }) ?? 0
        return palette[index % palette.count]
    }
}

private struct FinanceDailyFlowChart: View {
    let buckets: [FinanceDayBucket]
    let compact: Bool
    let currencyCode: String

    private struct Slice: Identifiable {
        let id: String
        let bucket: FinanceDayBucket
        let kind: String
        let value: Double
    }

    private var slices: [Slice] {
        buckets.flatMap { bucket in
            [
                Slice(id: "\(bucket.id)-in", bucket: bucket, kind: "Income", value: bucket.incomeValue),
                Slice(id: "\(bucket.id)-out", bucket: bucket, kind: "Spent", value: bucket.expenseValue),
            ]
        }
    }

    var body: some View {
        Chart(slices) { slice in
            BarMark(
                x: .value("Day", slice.bucket.day, unit: .day),
                y: .value("Amount", slice.value)
            )
            .foregroundStyle(by: .value("Type", slice.kind))
        }
        .chartForegroundStyleScale([
            "Income": LPColor.money,
            "Spent": LPColor.coral,
        ])
        .chartXAxis {
            AxisMarks(values: .stride(by: compact ? .day : .day, count: compact ? 5 : 1)) { value in
                if let date = value.as(Date.self) {
                    AxisValueLabel {
                        Text(date.formatted(.dateTime.day()))
                            .font(.caption2)
                    }
                }
                AxisGridLine()
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(currencyLabel(amount))
                            .font(.caption2)
                    }
                }
            }
        }
        .frame(height: 220)
    }

    private func currencyLabel(_ value: Double) -> String {
        value.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }
}

private struct FinanceYearChart: View {
    let buckets: [FinanceMonthBucket]
    let currencyCode: String

    var body: some View {
        Chart(buckets) { bucket in
            BarMark(
                x: .value("Month", bucket.month, unit: .month),
                y: .value("Net", bucket.netValue)
            )
            .foregroundStyle(bucket.net >= 0 ? LPColor.money : LPColor.coral)
        }
        // Plot by date, since several months share the same initial.
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { value in
                AxisValueLabel(centered: true) {
                    if let date = value.as(Date.self) {
                        Text(date.formatted(.dateTime.month(.narrow)))
                            .font(.caption2)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0))))
                            .font(.caption2)
                    }
                }
            }
        }
        .frame(height: 220)
    }
}

private struct FinanceCategoryBarChart: View {
    let categories: [FinanceCategoryTotal]
    let currencyCode: String

    var body: some View {
        let largest = max(categories.map(\.value).max() ?? 0, .leastNonzeroMagnitude)

        // Name and amount sit on their own line above each bar so they never overlap.
        VStack(spacing: 14) {
            ForEach(categories) { row in
                VStack(spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(row.category)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(LPColor.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(row.amount, format: .currency(code: currencyCode))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(LPColor.textSecondary)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                    Capsule()
                        .fill(LPColor.cardStroke.opacity(0.6))
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                Capsule()
                                    .fill(FinanceCategoryColors.color(for: row.category, in: categories).gradient)
                                    .frame(width: max(10, proxy.size.width * row.value / largest))
                            }
                        }
                        .frame(height: 10)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.top, 4)
    }
}

private struct FinanceCategoryPieChart: View {
    let categories: [FinanceCategoryTotal]
    let currencyCode: String
    @Binding var selection: String?

    private var total: Double {
        categories.reduce(0) { $0 + $1.value }
    }

    var body: some View {
        VStack(spacing: 16) {
            Chart(categories) { row in
                SectorMark(
                    angle: .value("Amount", row.value),
                    innerRadius: .ratio(0.52),
                    angularInset: 1.5
                )
                .foregroundStyle(FinanceCategoryColors.color(for: row.category, in: categories))
                .opacity(selection == nil || selection == row.category ? 1 : 0.35)
            }
            .chartAngleSelection(value: $selection)
            .frame(height: 200)

            if let selection, let row = categories.first(where: { $0.category == selection }) {
                VStack(spacing: 4) {
                    Text(row.category)
                        .font(.subheadline.weight(.semibold))
                    Text(row.amount, format: .currency(code: currencyCode))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(FinanceCategoryColors.color(for: row.category, in: categories))
                    Text(percentString(for: row))
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                }
                .frame(maxWidth: .infinity)
            }

            VStack(spacing: 8) {
                ForEach(categories) { row in
                    Button {
                        withAnimation(LPMotion.snappy) {
                            selection = selection == row.category ? nil : row.category
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(FinanceCategoryColors.color(for: row.category, in: categories))
                                .frame(width: 10, height: 10)
                            Text(row.category)
                                .foregroundStyle(LPColor.textPrimary)
                            Spacer()
                            Text(percentString(for: row))
                                .foregroundStyle(LPColor.textSecondary)
                            Text(row.amount, format: .currency(code: currencyCode).precision(.fractionLength(0)))
                                .foregroundStyle(LPColor.textSecondary)
                        }
                        .font(.caption)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(
                            selection == row.category ? LPColor.cardStroke.opacity(0.35) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func percentString(for row: FinanceCategoryTotal) -> String {
        guard total > 0 else { return "0%" }
        let pct = row.value / total * 100
        return String(format: "%.0f%%", pct)
    }
}

private struct FinanceRow: View {
    @Environment(\.modelContext) private var context
    let entry: FinanceEntry
    let currencyCode: String
    var onEdit: () -> Void

    @State private var confirmingDelete = false

    var body: some View {
        HStack(spacing: 4) {
            details
            Menu {
                actions
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LPColor.textSecondary)
                    .frame(width: 32, height: 40)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Options for \(entry.title)")
        }
        .confirmationDialog("Delete this transaction?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                withAnimation(.smooth) {
                    context.delete(entry)
                    try? context.save()
                }
            }
        } message: {
            Text(entry.title)
        }
    }

    @ViewBuilder
    private var actions: some View {
        Button("Edit", systemImage: "pencil", action: onEdit)
        Button("Delete", systemImage: "trash", role: .destructive) {
            confirmingDelete = true
        }
    }

    private var details: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(LPColor.textPrimary)
                HStack(spacing: 6) {
                    Text(FinanceAnalytics.categoryName(entry.category))
                    Text("·")
                    Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                }
                .font(.caption)
                .foregroundStyle(LPColor.textSecondary)
            }
            Spacer()
            Text(entry.signedAmount, format: .currency(code: currencyCode))
                .font(.body.weight(.semibold))
                .foregroundStyle(entry.kind == .income ? LPColor.money : LPColor.textPrimary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture(perform: onEdit)
        .contextMenu { actions }
    }
}

// MARK: - Editor

struct FinanceEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let entry: FinanceEntry?

    @State private var title: String
    @State private var amountString: String
    @State private var kind: FinanceKind
    @State private var category: String
    @State private var date: Date
    @State private var confirmingDelete = false

    private let categorySuggestions = ["General", "Food", "Transport", "Home", "Salary", "Fun"]

    init(entry: FinanceEntry? = nil) {
        self.entry = entry
        _title = State(initialValue: entry?.title ?? "")
        _amountString = State(
            initialValue: entry.map { "\($0.amount)" } ?? ""
        )
        _kind = State(initialValue: entry?.kind ?? .expense)
        _category = State(initialValue: entry.map { FinanceAnalytics.categoryName($0.category) } ?? "General")
        _date = State(initialValue: entry?.date ?? Date())
    }

    private var isEditing: Bool { entry != nil }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Amount", text: $amountString)
                    .keyboardType(.decimalPad)
                Picker("Type", selection: $kind) {
                    ForEach(FinanceKind.allCases) { k in
                        Text(k.label).tag(k)
                    }
                }
                .pickerStyle(.segmented)

                TextField("Category", text: $category)
                    .textInputAutocapitalization(.sentences)
                Picker("Category", selection: $category) {
                    ForEach(categorySuggestions, id: \.self) { suggestion in
                        Text(suggestion).tag(suggestion)
                    }
                }

                DatePicker("Date", selection: $date, displayedComponents: .date)

                if isEditing {
                    Section {
                        Button("Delete transaction", role: .destructive) {
                            confirmingDelete = true
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .confirmationDialog("Delete this transaction?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive, action: delete)
            }
            .navigationTitle(isEditing ? "Edit entry" : "Add entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                }
            }
            .lpAreaAccent(.money)
        }
        .presentationDetents([.large])
    }

    private func delete() {
        guard let entry else { return }
        let context = context
        dismiss()
        // Wait for the sheet to close before removing the model it shows.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            context.delete(entry)
            try? context.save()
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amount = Decimal(string: amountString.replacingOccurrences(of: ",", with: ".")),
              !trimmed.isEmpty else { return }
        let category = FinanceAnalytics.categoryName(self.category)

        if let entry {
            entry.title = trimmed
            entry.amount = amount
            entry.kind = kind
            entry.category = category
            entry.date = date
        } else {
            context.insert(
                FinanceEntry(title: trimmed, amount: amount, kind: kind, category: category, date: date)
            )
        }
        try? context.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        FinanceView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}