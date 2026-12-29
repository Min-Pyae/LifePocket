//
//  MeditationSession.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class MeditationSession {
    var startedAt: Date
    var endedAt: Date?
    var plannedMinutes: Int
    var completed: Bool

    init(plannedMinutes: Int, startedAt: Date = Date()) {
        self.plannedMinutes = plannedMinutes
        self.startedAt = startedAt
        self.completed = false
    }

    var elapsedMinutes: Int {
        let end = endedAt ?? Date()
        return max(1, Int(end.timeIntervalSince(startedAt) / 60))
    }
}

enum MeditationCalendar {
    static func completedDays(from sessions: [MeditationSession], calendar: Calendar = .current) -> Set<Date> {
        Set(
            sessions
                .filter(\.completed)
                .map { calendar.startOfDay(for: $0.startedAt) }
        )
    }

    static func minutes(on day: Date, sessions: [MeditationSession], calendar: Calendar = .current) -> Int {
        sessions
            .filter { $0.completed && calendar.isDate($0.startedAt, inSameDayAs: day) }
            .reduce(0) { $0 + $1.plannedMinutes }
    }

    static func streak(sessions: [MeditationSession], calendar: Calendar = .current) -> Int {
        let done = completedDays(from: sessions, calendar: calendar)
        var count = 0
        var cursor = calendar.startOfDay(for: Date())
        while done.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }
}