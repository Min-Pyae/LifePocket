//
//  NotesView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct NotesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Note.updatedAt, order: .reverse) private var notes: [Note]
    @State private var search = ""
    @State private var editor: EditorTarget?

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
        notes.sorted { lhs, rhs in
            if lhs.pinned != rhs.pinned { return lhs.pinned && !rhs.pinned }
            return lhs.updatedAt > rhs.updatedAt
        }
    }

    var body: some View {
        Group {
            if notes.isEmpty {
                LPEmptyState(
                    symbol: "note.text",
                    title: "No notes",
                    message: "Pin ideas you want close at hand.",
                    area: .notes
                )
            } else if filtered.isEmpty {
                LPEmptyState.search(search, area: .notes)
            } else {
                List {
                    ForEach(filtered) { note in
                        Button {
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
                }
                .listStyle(.insetGrouped)
                .lpListSurface()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground(.embedded)
        .searchable(text: $search, prompt: "Search notes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editor = EditorTarget(note: nil)
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("New note")
            }
        }
        .sheet(item: $editor) { target in
            NoteDetailSheet(note: target.note)
        }
        .lpAreaAccent(.notes)
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(filtered[index])
        }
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

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                Toggle("Pin", isOn: $pinned)
                    .tint(LPColor.coral)
                TextField("Write your note…", text: $text, axis: .vertical)
                    .lineLimit(5...20)
            }
            .navigationTitle(note == nil ? "New Note" : "Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedTitle.isEmpty && trimmedText.isEmpty)
                }
            }
            .lpAreaAccent(.notes)
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private func save() {
        guard !(trimmedTitle.isEmpty && trimmedText.isEmpty) else { return }
        if let note {
            if contentChanged { note.touch() }
            note.title = trimmedTitle
            note.body = trimmedText
            note.pinned = pinned
        } else {
            context.insert(Note(title: trimmedTitle, body: trimmedText, pinned: pinned))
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