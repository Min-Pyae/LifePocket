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

enum TodoStatus: String, CaseIterable, Identifiable {
    case todo
    case inProgress
    case done

    var id: String { rawValue }

    var label: String {
        switch self {
        case .todo: "To Do"
        case .inProgress: "In Progress"
        case .done: "Done"
        }
    }

    var symbol: String {
        switch self {
        case .todo: "circle"
        case .inProgress: "clock"
        case .done: "checkmark.circle"
        }
    }
}

@Model
final class TodoItem {
    var title: String
    var details: String
    var isCompleted: Bool
    /// Kept alongside `isCompleted` so existing tasks migrate cleanly.
    var isInProgress: Bool = false
    var priorityRaw: Int
    var dueDate: Date?
    var sortOrder: Int = 0
    var createdAt: Date
    var completedAt: Date?

    var priority: TodoPriority {
        get { TodoPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    var status: TodoStatus {
        get {
            if isCompleted { return .done }
            return isInProgress ? .inProgress : .todo
        }
        set {
            guard newValue != status else { return }
            switch newValue {
            case .todo:
                isInProgress = false
                setCompleted(false)
            case .inProgress:
                isInProgress = true
                setCompleted(false)
            case .done:
                // `isInProgress` is retained so unchecking returns the task to its previous status.
                setCompleted(true)
            }
        }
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
        setCompleted(!isCompleted)
    }

    private func setCompleted(_ completed: Bool) {
        isCompleted = completed
        completedAt = completed ? Date() : nil
    }
}