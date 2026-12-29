//
//  DaySummary.swift
//  LifePocket
//

import Foundation
import SwiftData

struct DaySummary {
    let todosDone: Int
    let todosTotal: Int
    let habitsDone: Int
    let habitsTotal: Int
    let focusMinutes: Int
    let meditationMinutes: Int
    let netFinance: Decimal

    var winScore: Int {
        todosDone + habitsDone + min(focusMinutes / 25, 4) + min(meditationMinutes / 10, 2)
    }

    static func make(
        todos: [TodoItem],
        habits: [Habit],
        focusSessions: [FocusSession],
        meditationSessions: [MeditationSession],
        finance: [FinanceEntry],
        calendar: Calendar = .current
    ) -> DaySummary {
        let today = Date()
        let todosToday = todos.filter { item in
            if let completedAt = item.completedAt, calendar.isDate(completedAt, inSameDayAs: today) { return true }
            if let due = item.dueDate, calendar.isDate(due, inSameDayAs: today) { return true }
            return calendar.isDate(item.createdAt, inSameDayAs: today)
        }
        let done = todosToday.filter(\.isCompleted).count

        let habitsDone = habits.filter { $0.isDone(on: today, calendar: calendar) }.count

        let focusMinutes = focusSessions
            .filter { session in
                session.completed && session.phase == .work
                    && calendar.isDate(session.startedAt, inSameDayAs: today)
            }
            .reduce(0) { $0 + $1.plannedMinutes }

        let meditationMinutes = meditationSessions
            .filter { $0.completed && calendar.isDate($0.startedAt, inSameDayAs: today) }
            .reduce(0) { $0 + $1.plannedMinutes }

        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: today)) ?? today
        let net = finance
            .filter { $0.date >= monthStart }
            .reduce(Decimal.zero) { $0 + $1.signedAmount }

        return DaySummary(
            todosDone: done,
            todosTotal: max(todosToday.count, done),
            habitsDone: habitsDone,
            habitsTotal: habits.count,
            focusMinutes: focusMinutes,
            meditationMinutes: meditationMinutes,
            netFinance: net
        )
    }
}