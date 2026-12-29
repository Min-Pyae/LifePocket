//
//  WeeklyReview.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class WeeklyReview {
    var weekStart: Date
    var ratingRaw: Int
    var wins: String
    var challenges: String
    var improvements: String
    var createdAt: Date

    var rating: JournalMood? {
        get { JournalMood(rawValue: ratingRaw) }
        set { ratingRaw = newValue?.rawValue ?? 0 }
    }

    init(weekStart: Date) {
        self.weekStart = weekStart
        self.ratingRaw = 0
        self.wins = ""
        self.challenges = ""
        self.improvements = ""
        self.createdAt = Date()
    }
}

enum ReviewWeek {
    static func start(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    static func shift(_ start: Date, by weeks: Int, calendar: Calendar = .current) -> Date {
        self.start(of: calendar.date(byAdding: .day, value: weeks * 7, to: start) ?? start, calendar: calendar)
    }

    static func contains(_ date: Date?, in start: Date) -> Bool {
        guard let date else { return false }
        return date >= start && date < shift(start, by: 1)
    }

    static func label(_ start: Date, calendar: Calendar = .current) -> String {
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        return (start..<end).formatted(.interval.month(.abbreviated).day().year())
    }

    /// Matches by overlap so reviews survive a time zone or first-weekday change.
    static func review(for start: Date, in reviews: [WeeklyReview], calendar: Calendar = .current) -> WeeklyReview? {
        let middle = calendar.date(byAdding: .day, value: 3, to: start) ?? start
        return reviews.first { review in
            let other = calendar.date(byAdding: .day, value: 3, to: review.weekStart) ?? review.weekStart
            return abs(other.timeIntervalSince(middle)) < 3.5 * 86_400
        }
    }
}
