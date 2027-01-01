//
//  Book.swift
//  LifePocket
//

import Foundation
import SwiftData

enum BookStatus: String, CaseIterable, Identifiable {
    case reading
    case wantToRead
    case finished

    var id: String { rawValue }

    var label: String {
        switch self {
        case .reading: "Reading"
        case .wantToRead: "Want to Read"
        case .finished: "Finished"
        }
    }

    var symbol: String {
        switch self {
        case .reading: "book"
        case .wantToRead: "bookmark"
        case .finished: "checkmark.seal"
        }
    }
}

@Model
final class Book {
    var title: String
    var author: String
    var genre: String
    var statusRaw: String
    var totalPages: Int
    var currentPage: Int
    var rating: Int
    var notes: String
    var coverIndex: Int
    var sortOrder: Int = 0
    var createdAt: Date
    var startedAt: Date?
    var finishedAt: Date?

    init(title: String, author: String = "", genre: String = "", totalPages: Int = 0, coverIndex: Int = 0) {
        self.title = title
        self.author = author
        self.genre = genre
        self.statusRaw = BookStatus.wantToRead.rawValue
        self.totalPages = max(0, totalPages)
        self.currentPage = 0
        self.rating = 0
        self.notes = ""
        self.coverIndex = coverIndex
        self.createdAt = Date()
    }

    var status: BookStatus {
        get { BookStatus(rawValue: statusRaw) ?? .wantToRead }
        set {
            guard newValue != status else { return }
            statusRaw = newValue.rawValue
            switch newValue {
            case .wantToRead:
                currentPage = 0
                startedAt = nil
                finishedAt = nil
            case .reading:
                if startedAt == nil { startedAt = Date() }
                if finishedAt != nil, totalPages > 0, currentPage >= totalPages { currentPage = 0 }
                finishedAt = nil
            case .finished:
                if startedAt == nil { startedAt = Date() }
                finishedAt = Date()
                currentPage = totalPages
            }
        }
    }

    var hasPages: Bool { totalPages > 0 }

    var progress: Double {
        if status == .finished { return 1 }
        guard hasPages else { return 0 }
        return min(1, Double(currentPage) / Double(totalPages))
    }

    var pagesLeft: Int { max(0, totalPages - currentPage) }

    /// Records reading progress, starting or finishing the book when appropriate.
    func updateProgress(to page: Int) {
        guard hasPages else { return }
        let clamped = min(totalPages, max(0, page))
        if clamped == totalPages {
            status = .finished
        } else if status == .finished || (status == .wantToRead && clamped > 0) {
            status = .reading
        }
        currentPage = clamped
    }
}
