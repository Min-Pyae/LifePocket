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
    @State private var selectedNote: Note?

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
            } else {
                List {
                    ForEach(filtered) { note in
                        Button {
                            selectedNote = note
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
                                Text(note.updatedAt, style: .relative)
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
        .lpScreenBackground()
        .navigationTitle("Notes")
        .lpSkyNavigationBar()
        .searchable(text: $search, prompt: "Search notes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    let note = Note()
                    context.insert(note)
                    selectedNote = note
                } label: {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .sheet(item: $selectedNote) { note in
            NoteDetailSheet(note: note)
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
    @Environment(\.dismiss) private var dismiss
    @Bindable var note: Note

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $note.title)
                Toggle("Pin", isOn: $note.pinned)
                    .tint(LPColor.coral)
                TextField("Write your note…", text: $note.body, axis: .vertical)
                    .lineLimit(5...20)
            }
            .navigationTitle("Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        note.touch()
                        dismiss()
                    }
                }
            }
            .lpAreaAccent(.notes)
        }
    }
}

#Preview {
    NavigationStack {
        NotesView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}