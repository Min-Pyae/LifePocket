//
//  StarterContent.swift
//  LifePocket
//

import Foundation
import SwiftData

/// A few starter tasks and habits added once, on the first launch after install.
enum StarterContent {
    private static let seededKey = "lp.starterContentSeeded"

    static func seedIfFirstLaunch(into context: ModelContext, defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: seededKey) else { return }

        do {
            // Anyone updating from an earlier version keeps their own content untouched.
            let usedBefore = defaults.dictionaryRepresentation().keys.contains { $0.hasPrefix("lp.") }
            if !usedBefore, try isEmpty(context) {
                insert(into: context)
                try context.save()
            }
            defaults.set(true, forKey: seededKey)
        } catch {
            context.rollback()
        }
    }

    private static func insert(into context: ModelContext) {
        let tasks: [(String, TodoPriority)] = [
            ("Plan my day", .high),
            ("Drink a glass of water", .medium),
            ("Take a short walk", .low),
        ]
        let now = Date()
        for (index, task) in tasks.enumerated() {
            let item = TodoItem(title: task.0, priority: task.1)
            // Tasks are listed newest first.
            item.createdAt = now.addingTimeInterval(-Double(index))
            context.insert(item)
        }

        context.insert(Habit(name: "Exercise", symbol: "dumbbell.fill", colorName: "coral", sortOrder: 0))
        context.insert(Habit(name: "Read", symbol: "book.fill", colorName: "teal", sortOrder: 1))
    }

    private static func isEmpty(_ context: ModelContext) throws -> Bool {
        try context.fetchCount(FetchDescriptor<TodoItem>()) == 0
            && context.fetchCount(FetchDescriptor<Habit>()) == 0
            && context.fetchCount(FetchDescriptor<Note>()) == 0
            && context.fetchCount(FetchDescriptor<JournalEntry>()) == 0
            && context.fetchCount(FetchDescriptor<FinanceEntry>()) == 0
            && context.fetchCount(FetchDescriptor<HealthMetric>()) == 0
            && context.fetchCount(FetchDescriptor<FocusSession>()) == 0
    }
}
