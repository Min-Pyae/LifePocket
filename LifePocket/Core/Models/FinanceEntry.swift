//
//  FinanceEntry.swift
//  LifePocket
//

import Foundation
import SwiftData

enum FinanceKind: String, Codable, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: "Expense"
        case .income: "Income"
        }
    }
}

@Model
final class FinanceEntry {
    var title: String
    var amount: Decimal
    var kindRaw: String
    var category: String
    var date: Date
    var createdAt: Date

    var kind: FinanceKind {
        get { FinanceKind(rawValue: kindRaw) ?? .expense }
        set { kindRaw = newValue.rawValue }
    }

    init(title: String, amount: Decimal, kind: FinanceKind, category: String = "General", date: Date = Date()) {
        self.title = title
        self.amount = amount
        self.kindRaw = kind.rawValue
        self.category = category
        self.date = date
        self.createdAt = Date()
    }

    var signedAmount: Decimal {
        kind == .income ? amount : -amount
    }
}