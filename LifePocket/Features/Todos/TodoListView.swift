//
//  TodoListView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct TodoListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var todos: [TodoItem]
    @State private var showingAdd = false
    @State private var filter: TodoFilter = .active

    enum TodoFilter: String, CaseIterable, Identifiable {
        case active, done, all
        var id: String { rawValue }
        var label: String {
            switch self {
            case .active: "Active"
            case .done: "Done"
            case .all: "All"
            }
        }
    }

    private var filtered: [TodoItem] {
        switch filter {
        case .active: todos.filter { !$0.isCompleted }
        case .done: todos.filter(\.isCompleted)
        case .all: todos
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if todos.isEmpty {
                    LPEmptyState(
                        symbol: "checklist",
                        title: "No tasks yet",
                        message: "Capture what matters today.",
                        area: .tasks
                    )
                } else {
                    List {
                        ForEach(filtered) { item in
                            TodoRow(item: item)
                                .listRowBackground(LPColor.card)
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.insetGrouped)
                    .lpListSurface()
                }
            }
            .lpScreenBackground()
            .navigationTitle("Tasks")
            .toolbarBackground(LPColor.background, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Filter", selection: $filter) {
                    ForEach(TodoFilter.allCases) { f in
                        Text(f.label).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(LPColor.background)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingAdd) {
                TodoEditorSheet()
            }
            .lpAreaAccent(.tasks)
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(filtered[index])
        }
    }
}

private struct TodoRow: View {
    @Environment(\.modelContext) private var context
    @Bindable var item: TodoItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                item.toggleComplete()
                try? context.save()
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isCompleted ? LPColor.money : LPColor.textSecondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .foregroundStyle(LPColor.textPrimary)
                    .strikethrough(item.isCompleted)
                if !item.details.isEmpty {
                    Text(item.details)
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                }
                HStack(spacing: 8) {
                    PriorityBadge(priority: item.priority)
                    if let due = item.dueDate {
                        Text(due, style: .date)
                            .font(.caption2)
                            .foregroundStyle(LPColor.textSecondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct PriorityBadge: View {
    let priority: TodoPriority

    var body: some View {
        Text(priority.label)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        switch priority {
        case .low: LPColor.brand
        case .medium: LPColor.tasks
        case .high: LPColor.coral
        }
    }
}

struct TodoEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var details = ""
    @State private var priority: TodoPriority = .medium
    @State private var hasDueDate = false
    @State private var dueDate = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Notes", text: $details, axis: .vertical)
                    .lineLimit(3...6)
                Picker("Priority", selection: $priority) {
                    ForEach(TodoPriority.allCases) { p in
                        Text(p.label).tag(p)
                    }
                }
                Toggle("Due date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Due", selection: $dueDate, displayedComponents: .date)
                }
            }
            .navigationTitle("New Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let item = TodoItem(
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            details: details,
                            priority: priority,
                            dueDate: hasDueDate ? dueDate : nil
                        )
                        guard !item.title.isEmpty else { return }
                        context.insert(item)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .lpAreaAccent(.tasks)
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    TodoListView()
        .modelContainer(LifePocketSchema.previewContainer)
}