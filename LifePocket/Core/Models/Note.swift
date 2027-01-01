//
//  Note.swift
//  LifePocket
//

import Foundation
import SwiftData

@Model
final class Note {
    var title: String
    var body: String
    var pinned: Bool
    var sortOrder: Int = 0
    var createdAt: Date
    var updatedAt: Date

    init(title: String = "", body: String = "", pinned: Bool = false) {
        self.title = title
        self.body = body
        self.pinned = pinned
        let now = Date()
        self.createdAt = now
        self.updatedAt = now
    }

    func touch() {
        updatedAt = Date()
    }
}