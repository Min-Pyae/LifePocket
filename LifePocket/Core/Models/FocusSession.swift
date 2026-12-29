//
//  FocusSession.swift
//  LifePocket
//

import Foundation
import SwiftData

enum FocusPhaseKind: String, Codable {
    case work
    case shortBreak
    case longBreak
}

@Model
final class FocusSession {
    var startedAt: Date
    var endedAt: Date?
    var plannedMinutes: Int
    var phaseRaw: String
    var completed: Bool

    var phase: FocusPhaseKind {
        get { FocusPhaseKind(rawValue: phaseRaw) ?? .work }
        set { phaseRaw = newValue.rawValue }
    }

    init(phase: FocusPhaseKind, plannedMinutes: Int, startedAt: Date = Date()) {
        self.phaseRaw = phase.rawValue
        self.plannedMinutes = plannedMinutes
        self.startedAt = startedAt
        self.completed = false
    }

    var elapsedMinutes: Int {
        let end = endedAt ?? Date()
        return max(0, Int(end.timeIntervalSince(startedAt) / 60))
    }
}