//
//  LifePocketSchema.swift
//  LifePocket
//

import Foundation
import SwiftData

enum LifePocketSchema {
    static let models: [any PersistentModel.Type] = [
        Note.self,
        JournalEntry.self,
        Book.self,
        TodoItem.self,
        Habit.self,
        HabitLog.self,
        FinanceEntry.self,
        HealthMetric.self,
        FocusSession.self,
        MeditationSession.self,
        Goal.self,
        GoalMilestone.self,
        Affirmation.self,
        WeeklyReview.self,
    ]

    static func makeContainer() throws -> ModelContainer {
        let schema = Schema(models)
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try ModelContainer(for: schema, configurations: [config])
    }

    static let previewContainer: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        guard let container = try? ModelContainer(for: Schema(models), configurations: [config]) else {
            fatalError("Failed to create preview container")
        }
        SampleData.seed(into: container.mainContext)
        return container
    }()
}