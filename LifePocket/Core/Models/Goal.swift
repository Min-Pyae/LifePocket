//
//  Goal.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class Goal {
    var title: String
    var details: String
    var colorName: String
    var targetDate: Date?
    /// Progress from 0 to 1, used only while the goal has no milestones.
    var manualProgress: Double
    var sortOrder: Int = 0
    var createdAt: Date
    var completedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \GoalMilestone.goal)
    var milestones: [GoalMilestone]

    init(title: String, details: String = "", colorName: String = "money", targetDate: Date? = nil) {
        self.title = title
        self.details = details
        self.colorName = colorName
        self.targetDate = targetDate
        self.manualProgress = 0
        self.createdAt = Date()
        self.milestones = []
    }

    var isCompleted: Bool { completedAt != nil }
    var sortedMilestones: [GoalMilestone] { milestones.sorted { $0.sortOrder < $1.sortOrder } }
    var doneCount: Int { milestones.filter(\.isDone).count }

    var progress: Double {
        if isCompleted { return 1 }
        guard !milestones.isEmpty else { return min(1, max(0, manualProgress)) }
        return Double(doneCount) / Double(milestones.count)
    }

    func addMilestone(_ title: String) {
        let next = (milestones.map(\.sortOrder).max() ?? -1) + 1
        milestones.append(GoalMilestone(title: title, sortOrder: next))
        syncCompletion()
    }

    func reorderMilestones(fromOffsets: IndexSet, toOffset: Int) {
        var ordered = sortedMilestones
        LPItemOrdering.move(&ordered, fromOffsets: fromOffsets, toOffset: toOffset)
        for (index, milestone) in ordered.enumerated() {
            milestone.sortOrder = index
        }
    }

    func toggle(_ milestone: GoalMilestone) {
        milestone.completedAt = milestone.isDone ? nil : Date()
        syncCompletion()
    }

    func remove(_ milestone: GoalMilestone) {
        let before = progress
        milestones.removeAll { $0 === milestone }
        if milestones.isEmpty {
            manualProgress = before
        } else {
            syncCompletion()
        }
    }

    func setManualProgress(_ value: Double) {
        manualProgress = min(1, max(0, (value * 100).rounded() / 100))
        setCompleted(manualProgress >= 1)
    }

    func setCompleted(_ completed: Bool) {
        guard completed != isCompleted else { return }
        completedAt = completed ? Date() : nil
    }

    private func syncCompletion() {
        guard !milestones.isEmpty else { return }
        setCompleted(doneCount == milestones.count)
    }
}

@Model
final class GoalMilestone {
    var title: String
    var sortOrder: Int
    var completedAt: Date?
    var goal: Goal?

    init(title: String, sortOrder: Int) {
        self.title = title
        self.sortOrder = sortOrder
    }

    var isDone: Bool { completedAt != nil }
}
