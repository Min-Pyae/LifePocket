//
//  HealthMetric.swift
//  LifePocket
//

import Foundation
import SwiftData

enum HealthMetricKind: String, Codable, CaseIterable, Identifiable {
    case water
    case sleep
    case steps
    case mood

    var id: String { rawValue }

    var label: String {
        switch self {
        case .water: "Water"
        case .sleep: "Sleep"
        case .steps: "Steps"
        case .mood: "Mood"
        }
    }

    var unit: String {
        switch self {
        case .water: "glasses"
        case .sleep: "hours"
        case .steps: "steps"
        case .mood: "/5"
        }
    }

    var symbol: String {
        switch self {
        case .water: "drop.fill"
        case .sleep: "moon.zzz.fill"
        case .steps: "figure.walk"
        case .mood: "face.smiling"
        }
    }
}

@Model
final class HealthMetric {
    var kindRaw: String
    var value: Double
    var date: Date
    var note: String

    var kind: HealthMetricKind {
        get { HealthMetricKind(rawValue: kindRaw) ?? .water }
        set { kindRaw = newValue.rawValue }
    }

    init(kind: HealthMetricKind, value: Double, date: Date = Date(), note: String = "") {
        self.kindRaw = kind.rawValue
        self.value = value
        self.date = date
        self.note = note
    }
}