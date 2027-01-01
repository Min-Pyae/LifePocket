//
//  BookEditorSheet.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct BookEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private struct Draft: Equatable {
        var title = ""
        var author = ""
        var genre = ""
        var status: BookStatus = .wantToRead
        var totalPages = ""
        var currentPage = ""
        var rating = 0
        var notes = ""
        var coverIndex = 0
        var startedAt = Date()
    }

    private static let genres = ["Fiction", "Fantasy", "Mystery", "Romance", "Sci-Fi", "Thriller", "Biography", "History", "Self-Help", "Business", "Poetry"]

    private let book: Book?
    private let original: Draft
    @State private var draft: Draft

    init(book: Book?, initialStatus: BookStatus = .wantToRead) {
        self.book = book
        var draft = Draft()
        if let book {
            draft.title = book.title
            draft.author = book.author
            draft.genre = book.genre
            draft.status = book.status
            draft.totalPages = book.hasPages ? String(book.totalPages) : ""
            draft.currentPage = book.currentPage > 0 ? String(book.currentPage) : ""
            draft.rating = book.rating
            draft.notes = book.notes
            draft.coverIndex = book.coverIndex
            draft.startedAt = book.startedAt ?? draft.startedAt
        } else {
            draft.status = initialStatus
            draft.coverIndex = Int.random(in: 0..<BookCoverPalette.colors.count)
        }
        original = draft
        _draft = State(initialValue: draft)
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func number(_ text: String) -> Int { min(99_999, max(0, Int(trimmed(text)) ?? 0)) }

    /// A book can't start in the future or after it was finished.
    private var latestStart: Date {
        let limit = (draft.status == .finished ? book?.finishedAt : nil) ?? Date()
        return max(limit, draft.startedAt)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 16) {
                        BookCover(title: trimmed(draft.title), author: trimmed(draft.author), colorIndex: draft.coverIndex, width: 100)
                        HStack(spacing: 0) {
                            ForEach(BookCoverPalette.colors.indices, id: \.self) { index in
                                coverDot(index).frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    .animation(.smooth(duration: 0.25), value: draft.coverIndex)
                }

                Section {
                    TextField("Title", text: $draft.title)
                        .textInputAutocapitalization(.words)
                    TextField("Author", text: $draft.author)
                        .textInputAutocapitalization(.words)
                    HStack {
                        TextField("Genre", text: $draft.genre)
                            .textInputAutocapitalization(.words)
                        Menu {
                            ForEach(Self.genres.sorted(), id: \.self) { genre in
                                Button(genre) { draft.genre = genre }
                            }
                        } label: {
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.footnote.weight(.semibold))
                                .frame(width: 32, height: 28)
                        }
                        .accessibilityLabel("Choose a genre")
                    }
                }

                Section {
                    Picker("Shelf", selection: $draft.status) {
                        ForEach(BookStatus.allCases) { status in
                            Text(status.label).tag(status)
                        }
                    }
                    pageField("Total pages", text: $draft.totalPages)
                    if draft.status == .reading, number(draft.totalPages) > 0 {
                        pageField("Current page", text: $draft.currentPage)
                    }
                    if draft.status != .wantToRead {
                        LPDatePicker("Start date", selection: $draft.startedAt, in: ...latestStart, displayedComponents: .date)
                    }
                }

                if draft.status == .finished {
                    Section("Rating") {
                        BookRating(rating: draft.rating, size: 24) { draft.rating = $0 }
                            .frame(maxWidth: .infinity)
                    }
                }

                Section("Notes & quotes") {
                    TextField("Thoughts, favorite lines…", text: $draft.notes, axis: .vertical)
                        .lineLimit(4...12)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(book == nil ? "Add Book" : "Edit Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmed(draft.title).isEmpty)
                }
            }
            .lpAreaAccent(.reading)
        }
        .interactiveDismissDisabled(draft != original)
    }

    private func pageField(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label)
            TextField("Optional", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(label)
        }
    }

    private func coverDot(_ index: Int) -> some View {
        let entry = BookCoverPalette.colors[index]
        let isSelected = draft.coverIndex == index
        return Button {
            draft.coverIndex = index
            LPHaptics.lightTap()
        } label: {
            Circle()
                .fill(entry.color)
                .frame(width: 24, height: 24)
                .padding(3)
                .overlay { Circle().strokeBorder(isSelected ? entry.color : .clear, lineWidth: 2) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(entry.name) cover")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func save() {
        let title = trimmed(draft.title)
        guard !title.isEmpty else { return }

        let target = book ?? Book(title: title)
        target.title = title
        target.author = trimmed(draft.author)
        target.genre = trimmed(draft.genre)
        target.notes = trimmed(draft.notes)
        target.coverIndex = draft.coverIndex
        target.rating = draft.rating
        target.totalPages = number(draft.totalPages)
        target.status = draft.status

        switch draft.status {
        case .reading:
            target.currentPage = 0
            target.updateProgress(to: number(draft.currentPage))
        case .finished:
            target.currentPage = target.totalPages
        case .wantToRead:
            target.currentPage = 0
        }

        if target.status != .wantToRead {
            target.startedAt = min(draft.startedAt, target.finishedAt ?? draft.startedAt)
        }

        if book == nil {
            let existing = (try? context.fetch(FetchDescriptor<Book>())) ?? []
            target.sortOrder = LPItemOrdering.nextSortOrder(among: existing, order: \.sortOrder)
            context.insert(target)
        }
        try? context.save()
        dismiss()
    }
}
