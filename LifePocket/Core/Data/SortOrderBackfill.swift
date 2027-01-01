//
//  SortOrderBackfill.swift
//  LifePocket
//

import Foundation
import SwiftData

/// Assigns `sortOrder` for content created before manual ordering existed.
enum SortOrderBackfill {
    private static let key = "lp.sortOrder.backfill.v1"

    static func runIfNeeded(in context: ModelContext, defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: key) else { return }
        backfillTodos(in: context)
        backfillNotes(in: context)
        backfillAffirmations(in: context)
        backfillBooks(in: context)
        backfillGoals(in: context)
        defaults.set(true, forKey: key)
        try? context.save()
    }

    private static func backfillTodos(in context: ModelContext) {
        guard let items = try? context.fetch(FetchDescriptor<TodoItem>()) else { return }
        let sorted = items.sorted { $0.createdAt > $1.createdAt }
        for (index, item) in sorted.enumerated() { item.sortOrder = index }
    }

    private static func backfillNotes(in context: ModelContext) {
        guard let items = try? context.fetch(FetchDescriptor<Note>()) else { return }
        let sorted = items.sorted { lhs, rhs in
            if lhs.pinned != rhs.pinned { return lhs.pinned && !rhs.pinned }
            return lhs.updatedAt > rhs.updatedAt
        }
        for (index, item) in sorted.enumerated() { item.sortOrder = index }
    }

    private static func backfillAffirmations(in context: ModelContext) {
        guard let items = try? context.fetch(FetchDescriptor<Affirmation>()) else { return }
        let sorted = items.sorted { $0.createdAt < $1.createdAt }
        for (index, item) in sorted.enumerated() { item.sortOrder = index }
    }

    private static func backfillBooks(in context: ModelContext) {
        guard let items = try? context.fetch(FetchDescriptor<Book>()) else { return }
        let sorted = items.sorted { $0.createdAt > $1.createdAt }
        for (index, item) in sorted.enumerated() { item.sortOrder = index }
    }

    private static func backfillGoals(in context: ModelContext) {
        guard let items = try? context.fetch(FetchDescriptor<Goal>()) else { return }
        let sorted = items.sorted { $0.createdAt > $1.createdAt }
        for (index, item) in sorted.enumerated() { item.sortOrder = index }
    }
}