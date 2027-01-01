//
//  AffirmationsView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct AffirmationsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Affirmation.sortOrder) private var affirmations: [Affirmation]
    @AppStorage("lp.affirmations.includeBuiltIn") private var includeBuiltIn = true

    @State private var offset = 0
    @State private var pinned: String?
    @State private var editor: EditorTarget?

    private struct EditorTarget: Identifiable {
        let id = UUID()
        let affirmation: Affirmation?
    }

    private var tint: Color { LPArea.affirmations.accent }

    private var pool: [String] {
        let mine = affirmations.map(\.text)
        return includeBuiltIn || mine.isEmpty ? mine + AffirmationLibrary.builtIn : mine
    }

    private var shownPinned: String? {
        guard let pinned, affirmations.contains(where: { $0.text == pinned }) else { return nil }
        return pinned
    }

    private var current: String { shownPinned ?? AffirmationLibrary.pick(from: pool, offset: offset) }

    var body: some View {
        List {
            Section {
                dailyCard
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
            }

            LPSection("My affirmations") {
                if affirmations.isEmpty {
                    Button {
                        editor = EditorTarget(affirmation: nil)
                    } label: {
                        Label("Write your own reminder", systemImage: "plus.circle.fill")
                            .foregroundStyle(tint)
                    }
                    .listRowBackground(LPColor.card)
                } else {
                    ForEach(affirmations) { item in
                        Button {
                            editor = EditorTarget(affirmation: item)
                        } label: {
                            Text(item.text)
                                .foregroundStyle(LPColor.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .leading) {
                            Button("Show", systemImage: "quote.opening") {
                                withAnimation(.smooth) { pinned = item.text }
                            }
                            .tint(tint)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                if pinned == item.text { pinned = nil }
                                context.delete(item)
                                try? context.save()
                            }
                            .tint(.red)
                        }
                        .listRowBackground(LPColor.card)
                    }
                    .onDelete(perform: deleteAffirmations)
                    .onMove(perform: moveAffirmations)
                }
            }

            if !affirmations.isEmpty {
                Section {
                    Toggle("Include built-in affirmations", isOn: $includeBuiltIn)
                        .tint(tint)
                        .listRowBackground(LPColor.card)
                } footer: {
                    Text("Turn this off to see only your own.").lpWallpaperText()
                }
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .lpScreenBackground()
        .lpPushedTitle("Affirmations")
        .lpSkyNavigationBar()
        .toolbar {
            if !affirmations.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    LPReorderToolbarButton()
                }
            }
        }
        .lpFloatingAddButton(area: .affirmations, label: "Add affirmation") {
            editor = EditorTarget(affirmation: nil)
        }
        .sheet(item: $editor) { target in
            AffirmationEditorSheet(affirmation: target.affirmation) { saved in
                pinned = saved
            }
        }
        .lpAreaAccent(.affirmations)
    }

    private func deleteAffirmations(at offsets: IndexSet) {
        for index in offsets {
            let item = affirmations[index]
            if pinned == item.text { pinned = nil }
            context.delete(item)
        }
        try? context.save()
    }

    private func moveAffirmations(from source: IndexSet, to destination: Int) {
        LPItemOrdering.applyMove(to: affirmations, fromOffsets: source, toOffset: destination, order: \.sortOrder)
        try? context.save()
    }

    private var dailyCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "quote.opening")
                .font(.title2)
                .foregroundStyle(tint)
            Text(offset == 0 && shownPinned == nil ? "Today's affirmation" : "Affirmation")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(LPColor.textSecondary)
            Text(current)
                .font(.system(.title2, design: .serif, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(LPColor.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 100)
                .id(current)
                .transition(.opacity)
            HStack(spacing: 12) {
                Button {
                    LPHaptics.lightTap()
                    withAnimation(.smooth) {
                        pinned = nil
                        offset += 1
                    }
                } label: {
                    cardAction("Another", symbol: "arrow.triangle.2.circlepath")
                }
                .disabled(pool.count < 2 && shownPinned == nil)
                ShareLink(item: current) {
                    cardAction("Share", symbol: "square.and.arrow.up")
                }
            }
            .buttonStyle(.lpPressable)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .lpWallpaperBacking(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func cardAction(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .frame(minHeight: 38)
            .background(LPColor.card, in: Capsule())
    }
}

private struct AffirmationEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let affirmation: Affirmation?
    let onSave: (String) -> Void

    @State private var text: String
    @State private var confirmingDelete = false
    @FocusState private var focused: Bool

    init(affirmation: Affirmation?, onSave: @escaping (String) -> Void) {
        self.affirmation = affirmation
        self.onSave = onSave
        _text = State(initialValue: affirmation?.text ?? "")
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("I am capable of…", text: $text, axis: .vertical)
                    .lineLimit(3...8)
                    .focused($focused)
                if affirmation != nil {
                    Section {
                        LPDeleteButton(title: "Delete affirmation") { confirmingDelete = true }
                    }
                }
            }
            .confirmationDialog("Delete this affirmation?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    guard let affirmation else { return }
                    dismiss()
                    context.lpDeleteAfterDismiss(affirmation)
                }
            }
            .navigationTitle(affirmation == nil ? "New Affirmation" : "Edit Affirmation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard !trimmed.isEmpty else { return }
                        if let affirmation {
                            affirmation.text = trimmed
                        } else {
                            let existing = (try? context.fetch(FetchDescriptor<Affirmation>())) ?? []
                            let item = Affirmation(text: trimmed)
                            item.sortOrder = LPItemOrdering.nextSortOrder(among: existing, order: \.sortOrder)
                            context.insert(item)
                        }
                        try? context.save()
                        onSave(trimmed)
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                }
            }
            .onAppear { if affirmation == nil { focused = true } }
            .lpAreaAccent(.affirmations)
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(text != (affirmation?.text ?? ""))
    }
}
