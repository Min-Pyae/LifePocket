//
//  SampleData.swift
//  LifePocket
//

import Foundation
import SwiftData

enum SampleData {
    static func seed(into context: ModelContext) {
        let habits = [
            Habit(name: "Morning stretch", symbol: "figure.flexibility", colorName: "violet", sortOrder: 0),
            Habit(name: "Read 10 pages", symbol: "book.fill", colorName: "teal", sortOrder: 1),
            Habit(name: "No phone after 10pm", symbol: "moon.stars.fill", colorName: "coral", sortOrder: 2),
        ]
        habits.forEach { context.insert($0) }
        habits[0].toggle(on: Date())

        let todoA = TodoItem(title: "Plan the week", priority: .high)
        todoA.sortOrder = 0
        context.insert(todoA)
        let started = TodoItem(title: "Reply to messages", priority: .medium, dueDate: Date())
        started.status = .inProgress
        started.sortOrder = 1
        context.insert(started)

        let done = TodoItem(title: "Water the plants", priority: .low)
        done.isCompleted = true
        done.completedAt = Date()
        done.sortOrder = 2
        context.insert(done)

        let note = Note(title: "Ideas", body: "Ship small wins every day.", pinned: true)
        note.sortOrder = 0
        context.insert(note)
        context.insert(JournalEntry(title: "A calm start", body: "Went for a walk before work and felt much clearer.", mood: .good))

        let dune = Book(title: "Dune", author: "Frank Herbert", genre: "Sci-Fi", totalPages: 412, coverIndex: 4)
        dune.sortOrder = 0
        dune.updateProgress(to: 180)
        context.insert(dune)
        let circe = Book(title: "Circe", author: "Madeline Miller", genre: "Fantasy", totalPages: 393, coverIndex: 0)
        circe.sortOrder = 1
        circe.updateProgress(to: 90)
        context.insert(circe)
        let educated = Book(title: "Educated", author: "Tara Westover", genre: "Biography", totalPages: 334, coverIndex: 1)
        educated.sortOrder = 2
        context.insert(educated)
        let finished = Book(title: "Atomic Habits", author: "James Clear", genre: "Self-Help", totalPages: 320, coverIndex: 3)
        finished.sortOrder = 3
        finished.status = .finished
        finished.rating = 5
        context.insert(finished)

        let cal = Calendar.current
        func dayOffset(_ offset: Int) -> Date {
            cal.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        }
        func at(_ offset: Int, hour: Int, minute: Int = 0) -> Date {
            var components = cal.dateComponents([.year, .month, .day], from: dayOffset(offset))
            components.hour = hour
            components.minute = minute
            return cal.date(from: components) ?? Date()
        }

        let standup = CalendarEvent(
            title: "Team standup",
            location: "Zoom",
            startAt: at(0, hour: 10),
            kind: .meeting,
            colorName: "teal"
        )
        context.insert(standup)
        context.insert(CalendarEvent(
            title: "Focus block",
            notes: "Deep work on Life Pocket.",
            startAt: at(0, hour: 14),
            endAt: at(0, hour: 16),
            kind: .personal,
            colorName: "violet"
        ))
        context.insert(CalendarEvent(
            title: "Weekly review",
            startAt: at(0, hour: 9),
            isAllDay: true,
            kind: .reminder,
            colorName: "coral"
        ))
        context.insert(CalendarEvent(
            title: "Dentist",
            location: "Oak Street",
            startAt: at(2, hour: 11, minute: 30),
            kind: .other,
            colorName: "rose"
        ))
        context.insert(CalendarEvent(
            title: "Rent due",
            startAt: at(5, hour: 9),
            isAllDay: true,
            kind: .deadline,
            colorName: "tasks"
        ))
        context.insert(FinanceEntry(title: "Coffee", amount: 5.50, kind: .expense, category: "Food", date: dayOffset(0)))
        context.insert(FinanceEntry(title: "Lunch", amount: 14, kind: .expense, category: "Food", date: dayOffset(-1)))
        context.insert(FinanceEntry(title: "Bus pass", amount: 45, kind: .expense, category: "Transport", date: dayOffset(-2)))
        context.insert(FinanceEntry(title: "Groceries", amount: 68.20, kind: .expense, category: "Home", date: dayOffset(-4)))
        context.insert(FinanceEntry(title: "Paycheck", amount: 1200, kind: .income, category: "Salary", date: dayOffset(-3)))
        context.insert(FinanceEntry(title: "Streaming", amount: 12.99, kind: .expense, category: "Fun", date: dayOffset(-6)))
    }
}