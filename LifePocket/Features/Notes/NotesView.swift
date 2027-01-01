//
//  NotesView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct NotesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Note.sortOrder) private var notes: [Note]
    @AppStorage("lp.notes.sort") private var sortRaw = NoteSort.manual.rawValue
    @State private var search = ""
    @State private var editor: EditorTarget?
    @State private var listEditMode: EditMode = .inactive

    private enum NoteSort: String, CaseIterable, Identifiable {
        case manual = "My order"
        case updated = "Recently updated"
        case created = "Recently created"
        case title = "Title"
        var id: String { rawValue }
    }

    private var sort: NoteSort { NoteSort(rawValue: sortRaw) ?? .manual }
    private var canReorder: Bool { sort == .manual && search.isEmpty }
    private var listIsEmpty: Bool { notes.isEmpty || filtered.isEmpty }
    private var isListEditing: Bool { listEditMode == .active }
    private var showNotesList: Bool { !notes.isEmpty && !filtered.isEmpty }

    private var notesList: some View {
        List {
            Section {
                ForEach(filtered) { note in
                Button {
                    guard !isListEditing else { return }
                    editor = EditorTarget(note: note)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(note.title.isEmpty ? "Untitled" : note.title)
                                .font(.headline)
                                .foregroundStyle(LPColor.textPrimary)
                            if note.pinned {
                                Image(systemName: "pin.fill")
                                    .font(.caption)
                                    .foregroundStyle(LPColor.coral)
                            }
                        }
                        if !note.body.isEmpty {
                            Text(note.body)
                                .font(.subheadline)
                                .foregroundStyle(LPColor.textSecondary)
                                .lineLimit(2)
                        }
                        Text(note.updatedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(LPColor.textSecondary.opacity(0.8))
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(LPColor.card)
                }
                .onDelete(perform: delete)
                .lpListMoveIfEnabled(canReorder, perform: move)
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
    }

    private struct EditorTarget: Identifiable {
        let id = UUID()
        let note: Note?
    }

    private var filtered: [Note] {
        guard !search.isEmpty else { return sortedNotes }
        return sortedNotes.filter {
            $0.title.localizedCaseInsensitiveContains(search)
                || $0.body.localizedCaseInsensitiveContains(search)
        }
    }

    private var sortedNotes: [Note] {
        switch sort {
        case .manual:
            return notes
        case .updated:
            return notes.sorted { lhs, rhs in
                if lhs.pinned != rhs.pinned { return lhs.pinned && !rhs.pinned }
                return lhs.updatedAt > rhs.updatedAt
            }
        case .created:
            return notes.sorted { lhs, rhs in
                if lhs.pinned != rhs.pinned { return lhs.pinned && !rhs.pinned }
                return lhs.createdAt > rhs.createdAt
            }
        case .title:
            return notes.sorted { lhs, rhs in
                if lhs.pinned != rhs.pinned { return lhs.pinned && !rhs.pinned }
                return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
        }
    }

    var body: some View {
        ZStack {
            notesList
                .opacity(showNotesList ? 1 : 0)
                .allowsHitTesting(showNotesList)
                .accessibilityHidden(!showNotesList)

            if notes.isEmpty {
                LPEmptyState(
                    symbol: "note.text",
                    title: "No notes",
                    message: "Pin ideas you want close at hand.",
                    area: .notes
                )
            } else if filtered.isEmpty {
                LPEmptyState.search(search, area: .notes)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground(.embedded)
        .searchable(text: $search, prompt: "Search notes")
        .toolbar {
            if !notes.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort by", selection: $sortRaw) {
                            ForEach(NoteSort.allCases) { option in
                                Text(option.rawValue).tag(option.rawValue)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .accessibilityLabel("Sort notes")
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !listIsEmpty {
                    LPListEditToolbarButton()
                }
                Button {
                    editor = EditorTarget(note: nil)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("New note")
            }
        }
        .sheet(item: $editor) { target in
            NoteDetailSheet(note: target.note)
        }
        .environment(\.editMode, $listEditMode)
        .lpAreaAccent(.notes)
    }

    private func delete(at offsets: IndexSet) {
        listEditMode = .inactive

        let willEmptyNotes = notes.count == offsets.count && offsets.count == filtered.count
        if willEmptyNotes {
            search = ""
        }

        let toDelete = offsets.map { filtered[$0] }
        for note in toDelete {
            context.delete(note)
        }
        try? context.save()
    }

    private func move(from source: IndexSet, to destination: Int) {
        guard canReorder else { return }
        LPItemOrdering.applyMove(to: filtered, fromOffsets: source, toOffset: destination, order: \.sortOrder)
        try? context.save()
    }
}

private struct NoteDetailSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let note: Note?
    @State private var title: String
    @State private var text: String
    @State private var pinned: Bool

    init(note: Note?) {
        self.note = note
        _title = State(initialValue: note?.title ?? "")
        _text = State(initialValue: note?.body ?? "")
        _pinned = State(initialValue: note?.pinned ?? false)
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var contentChanged: Bool {
        trimmedTitle != (note?.title ?? "") || trimmedText != (note?.body ?? "")
    }
    private var hasChanges: Bool { contentChanged || pinned != (note?.pinned ?? false) }

    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case title, body
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        TextField("Title", text: $title, axis: .vertical)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(LPColor.textPrimary)
                            .focused($focus, equals: .title)

                        noteWritingBlock(minHeight: max(320, geo.size.height - 120))
                    }
                    .padding(LPTheme.cardPadding)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .topLeading)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .lpScreenBackground(.plain)
            .navigationTitle(note == nil ? "New Note" : "Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        pinned.toggle()
                        LPHaptics.lightTap()
                    } label: {
                        Image(systemName: pinned ? "pin.fill" : "pin")
                    }
                    .accessibilityLabel(pinned ? "Unpin note" : "Pin note")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedTitle.isEmpty && trimmedText.isEmpty)
                }
            }
            .lpAreaAccent(.notes)
            .lpTapAnywhereDismissesKeyboard()
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private func noteWritingBlock(minHeight: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text("Write your note…")
                    .font(.body)
                    .foregroundStyle(LPColor.textSecondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $text)
                .font(.body)
                .foregroundStyle(LPColor.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($focus, equals: .body)
                .frame(minHeight: minHeight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func save() {
        guard !(trimmedTitle.isEmpty && trimmedText.isEmpty) else { return }
        if let note {
            if contentChanged { note.touch() }
            note.title = trimmedTitle
            note.body = trimmedText
            note.pinned = pinned
        } else {
            let existing = (try? context.fetch(FetchDescriptor<Note>())) ?? []
            let newNote = Note(title: trimmedTitle, body: trimmedText, pinned: pinned)
            newNote.sortOrder = LPItemOrdering.nextSortOrder(among: existing, order: \.sortOrder)
            context.insert(newNote)
        }
        try? context.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        NotesView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}