//
//  FinanceAnalytics.swift
//  LifePocket
//

import Foundation

enum FinancePeriod: String, CaseIterable, Identifiable {
    case day
    case week
    case month
    case year

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "Day"
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        }
    }
}

enum FinanceScope: Equatable {
    case day(Date)
    case week(containing: Date)
    case month(containing: Date)
    case year(containing: Date)

    static func make(period: FinancePeriod, anchor: Date) -> FinanceScope {
        switch period {
        case .day: .day(anchor)
        case .week: .week(containing: anchor)
        case .month: .month(containing: anchor)
        case .year: .year(containing: anchor)
        }
    }
}

struct FinanceDayBucket: Identifiable {
    let id: Date
    let day: Date
    let income: Decimal
    let expense: Decimal

    var net: Decimal { income - expense }

    var incomeValue: Double { FinanceAnalytics.double(income) }
    var expenseValue: Double { FinanceAnalytics.double(expense) }
    var netValue: Double { FinanceAnalytics.double(net) }

    var shortLabel: String {
        day.formatted(.dateTime.day())
    }

    var axisLabel: String {
        day.formatted(.dateTime.month(.abbreviated).day())
    }
}

struct FinanceMonthBucket: Identifiable {
    let id: Date
    let month: Date
    let income: Decimal
    let expense: Decimal

    var net: Decimal { income - expense }
    var incomeValue: Double { FinanceAnalytics.double(income) }
    var expenseValue: Double { FinanceAnalytics.double(expense) }
    var netValue: Double { FinanceAnalytics.double(net) }

    var label: String {
        month.formatted(.dateTime.month(.narrow))
    }
}

struct FinanceCategoryTotal: Identifiable {
    let id: String
    let category: String
    let amount: Decimal
    var value: Double { FinanceAnalytics.double(amount) }
}

struct FinanceTotals {
    var income: Decimal = 0
    var expense: Decimal = 0
    var net: Decimal { income - expense }
}

enum FinanceAnalytics {
    static func double(_ decimal: Decimal) -> Double {
        NSDecimalNumber(decimal: decimal).doubleValue
    }

    static func interval(for scope: FinanceScope, calendar: Calendar = .current) -> DateInterval? {
        switch scope {
        case .day(let date):
            let start = calendar.startOfDay(for: date)
            guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
            return DateInterval(start: start, end: end)
        case .week(let date):
            return calendar.dateInterval(of: .weekOfYear, for: date)
        case .month(let date):
            return calendar.dateInterval(of: .month, for: date)
        case .year(let date):
            return calendar.dateInterval(of: .year, for: date)
        }
    }

    static func entries(_ entries: [FinanceEntry], in interval: DateInterval) -> [FinanceEntry] {
        entries.filter { $0.date >= interval.start && $0.date < interval.end }
    }

    static func totals(for entries: [FinanceEntry]) -> FinanceTotals {
        var result = FinanceTotals()
        for entry in entries {
            switch entry.kind {
            case .income: result.income += entry.amount
            case .expense: result.expense += entry.amount
            }
        }
        return result
    }

    static func dailyBuckets(
        entries: [FinanceEntry],
        in interval: DateInterval,
        calendar: Calendar = .current
    ) -> [FinanceDayBucket] {
        var cursor = calendar.startOfDay(for: interval.start)
        let end = interval.end
        var buckets: [FinanceDayBucket] = []

        while cursor < end {
            let next = calendar.date(byAdding: .day, value: 1, to: cursor) ?? end
            let slice = entries.filter { $0.date >= cursor && $0.date < next }
            let totals = totals(for: slice)
            buckets.append(
                FinanceDayBucket(id: cursor, day: cursor, income: totals.income, expense: totals.expense)
            )
            cursor = next
        }
        return buckets
    }

    static func monthlyBuckets(
        entries: [FinanceEntry],
        in interval: DateInterval,
        calendar: Calendar = .current
    ) -> [FinanceMonthBucket] {
        guard let monthStart = calendar.dateInterval(of: .month, for: interval.start)?.start else { return [] }
        var cursor = monthStart
        let end = interval.end
        var buckets: [FinanceMonthBucket] = []

        while cursor < end {
            guard let monthInterval = calendar.dateInterval(of: .month, for: cursor) else { break }
            let slice = entries.filter { $0.date >= monthInterval.start && $0.date < monthInterval.end }
            let totals = totals(for: slice)
            buckets.append(
                FinanceMonthBucket(id: cursor, month: cursor, income: totals.income, expense: totals.expense)
            )
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }
        return buckets
    }

    /// Trims a category and capitalizes its first letter, keeping the rest as typed (e.g. "TV").
    static func categoryName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "General" }
        return first.uppercased() + trimmed.dropFirst()
    }

    static func expenseCategories(for entries: [FinanceEntry], limit: Int = 8) -> [FinanceCategoryTotal] {
        var map: [String: (name: String, amount: Decimal)] = [:]
        for entry in entries where entry.kind == .expense {
            let name = categoryName(entry.category)
            let key = name.lowercased()
            map[key, default: (name, 0)].amount += entry.amount
        }
        return map
            .map { FinanceCategoryTotal(id: $0.key, category: $0.value.name, amount: $0.value.amount) }
            .sorted { $0.amount > $1.amount }
            .prefix(limit)
            .map { $0 }
    }

    static func periodTitle(scope: FinanceScope, calendar: Calendar = .current) -> String {
        switch scope {
        case .day(let date):
            return date.formatted(date: .complete, time: .omitted)
        case .week(let date):
            guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return "" }
            let start = interval.start.formatted(.dateTime.month(.abbreviated).day())
            let end = calendar.date(byAdding: .day, value: -1, to: interval.end)?
                .formatted(.dateTime.month(.abbreviated).day().year()) ?? ""
            return "\(start) – \(end)"
        case .month(let date):
            return date.formatted(.dateTime.month(.wide).year())
        case .year(let date):
            return date.formatted(.dateTime.year())
        }
    }

    static func step(scope: FinanceScope, offset: Int, calendar: Calendar = .current) -> Date {
        let anchor: Date
        switch scope {
        case .day(let d): anchor = d
        case .week(let d): anchor = d
        case .month(let d): anchor = d
        case .year(let d): anchor = d
        }
        let component: Calendar.Component
        switch scope {
        case .day: component = .day
        case .week: component = .weekOfYear
        case .month: component = .month
        case .year: component = .year
        }
        return calendar.date(byAdding: component, value: offset, to: anchor) ?? anchor
    }

    static func canStepForward(scope: FinanceScope, calendar: Calendar = .current) -> Bool {
        let next = step(scope: scope, offset: 1, calendar: calendar)
        return next <= Date()
    }
}