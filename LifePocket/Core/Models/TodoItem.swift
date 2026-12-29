//
//  TodoItem.swift
//  LifePocket
//

import Foundation
import SwiftData

enum TodoPriority: Int, Codable, CaseIterable, Identifiable {
    case low = 0
    case medium = 1
    case high = 2

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }
}

@Model
final class TodoItem {
    var title: String
    var details: String
    var isCompleted: Bool
    var priorityRaw: Int
    var dueDate: Date?
    var createdAt: Date
    var completedAt: Date?

    var priority: TodoPriority {
        get { TodoPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    init(
        title: String,
        details: String = "",
        priority: TodoPriority = .medium,
        dueDate: Date? = nil
    ) {
        self.title = title
        self.details = details
        self.isCompleted = false
        self.priorityRaw = priority.rawValue
        self.dueDate = dueDate
        self.createdAt = Date()
    }

    func toggleComplete() {
        isCompleted.toggle()
        completedAt = isCompleted ? Date() : nil
    }
}