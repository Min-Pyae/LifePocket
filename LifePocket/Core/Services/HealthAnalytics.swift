//
//  HealthAnalytics.swift
//  LifePocket
//

import Foundation

struct HealthBucket: Identifiable {
    let date: Date
    let value: Double
    var id: Date { date }
}

enum HealthAnalytics {
    static func metrics(_ metrics: [HealthMetric], in interval: DateInterval) -> [HealthMetric] {
        metrics.filter { $0.date >= interval.start && $0.date < interval.end }
    }

    /// One value per logged day: the total, or the average for mood.
    static func dailyValues(_ metrics: [HealthMetric], kind: HealthMetricKind, calendar: Calendar = .current) -> [HealthBucket] {
        let grouped = Dictionary(grouping: metrics.filter { $0.kind == kind }) { calendar.startOfDay(for: $0.date) }
        return grouped.map { day, entries in
            let total = entries.reduce(0) { $0 + $1.value }
            return HealthBucket(date: day, value: kind == .mood ? total / Double(entries.count) : total)
        }
        .sorted { $0.date < $1.date }
    }

    /// Average across days that have an entry.
    static func average(_ buckets: [HealthBucket]) -> Double? {
        guard !buckets.isEmpty else { return nil }
        return buckets.reduce(0) { $0 + $1.value } / Double(buckets.count)
    }

    static func chartBuckets(_ metrics: [HealthMetric], kind: HealthMetricKind, period: FinancePeriod, calendar: Calendar = .current) -> [HealthBucket] {
        switch period {
        case .day:
            let grouped = Dictionary(grouping: metrics.filter { $0.kind == kind }) {
                calendar.dateInterval(of: .hour, for: $0.date)?.start ?? $0.date
            }
            return grouped.map { hour, entries in
                let total = entries.reduce(0) { $0 + $1.value }
                return HealthBucket(date: hour, value: kind == .mood ? total / Double(entries.count) : total)
            }
            .sorted { $0.date < $1.date }
        case .week, .month:
            return dailyValues(metrics, kind: kind, calendar: calendar)
        case .year:
            let grouped = Dictionary(grouping: dailyValues(metrics, kind: kind, calendar: calendar)) {
                calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
            }
            return grouped.compactMap { month, days in
                average(days).map { HealthBucket(date: month, value: $0) }
            }
            .sorted { $0.date < $1.date }
        }
    }
}

extension HealthMetricKind {
    var dailyGoal: Double {
        switch self {
        case .water: 8
        case .sleep: 8
        case .steps: 10_000
        case .mood: 5
        }
    }

    func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(self == .steps ? 0...0 : 0...1)))
    }

    func format(_ value: Double) -> String {
        switch self {
        case .mood: "\(number(value))/5"
        case .water: "\(number(value)) \(value == 1 ? "glass" : "glasses")"
        case .sleep: "\(number(value)) hr"
        case .steps: "\(number(value)) steps"
        }
    }
}
