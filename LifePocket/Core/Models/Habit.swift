//
//  Habit.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class Habit {
    var name: String
    var symbol: String
    var colorName: String
    var sortOrder: Int
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \HabitLog.habit)
    var logs: [HabitLog]

    init(name: String, symbol: String = "star.fill", colorName: String = "mint", sortOrder: Int = 0) {
        self.name = name
        self.symbol = symbol
        self.colorName = colorName
        self.sortOrder = sortOrder
        self.createdAt = Date()
        self.logs = []
    }

    func isDone(on day: Date, calendar: Calendar = .current) -> Bool {
        logs.contains { calendar.isDate($0.day, inSameDayAs: day) }
    }

    func toggle(on day: Date, calendar: Calendar = .current) {
        if let index = logs.firstIndex(where: { calendar.isDate($0.day, inSameDayAs: day) }) {
            logs.remove(at: index)
        } else {
            logs.append(HabitLog(day: calendar.startOfDay(for: day)))
        }
    }

    func streakEndingToday(calendar: Calendar = .current) -> Int {
        var count = 0
        var cursor = calendar.startOfDay(for: Date())
        while isDone(on: cursor, calendar: calendar) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    /// Distinct completed days, normalized to the start of each day.
    func completedDays(calendar: Calendar = .current) -> Set<Date> {
        Set(logs.map { calendar.startOfDay(for: $0.day) })
    }

    func longestStreak(calendar: Calendar = .current) -> Int {
        var best = 0
        var run = 0
        var previous: Date?
        for day in completedDays(calendar: calendar).sorted() {
            if let previous, calendar.dateComponents([.day], from: previous, to: day).day == 1 {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = day
        }
        return best
    }
}

@Model
final class HabitLog {
    var day: Date
    var habit: Habit?

    init(day: Date) {
        self.day = day
    }
}