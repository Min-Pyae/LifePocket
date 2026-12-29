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
    @State private var filter: TodoFilter = .all

    enum TodoFilter: String, CaseIterable, Identifiable {
        case all, todo, inProgress, done
        var id: String { rawValue }

        /// The status this filter shows, or `nil` for every task.
        var status: TodoStatus? {
            switch self {
            case .todo: .todo
            case .inProgress: .inProgress
            case .done: .done
            case .all: nil
            }
        }

        var label: String { status?.label ?? "All" }

        init(status: TodoStatus) {
            switch status {
            case .todo: self = .todo
            case .inProgress: self = .inProgress
            case .done: self = .done
            }
        }
    }

    private var filtered: [TodoItem] {
        guard let status = filter.status else { return todos }
        return todos.filter { $0.status == status }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !todos.isEmpty {
                filterChips
            }

            Group {
                if todos.isEmpty {
                    LPEmptyState(
                        symbol: "checklist",
                        title: "No tasks yet",
                        message: "Capture what matters today.",
                        area: .tasks
                    )
                } else if filtered.isEmpty {
                    filterEmptyState
                } else {
                    List {
                        ForEach(filtered) { item in
                            TodoRow(item: item)
                                .listRowBackground(LPColor.card)
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.insetGrouped)
                    .contentMargins(.top, 12, for: .scrollContent)
                    .lpListSurface()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .lpScreenBackground(.embedded)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showingAdd = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add task")
            }
        }
        .sheet(isPresented: $showingAdd) {
            TodoEditorSheet(initialStatus: filter == .inProgress ? .inProgress : .todo) { status in
                if filter != .all { filter = TodoFilter(status: status) }
            }
        }
        .lpAreaAccent(.tasks)
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TodoFilter.allCases) { f in
                    let isSelected = f == filter
                    Button {
                        withAnimation(.smooth(duration: 0.25)) { filter = f }
                    } label: {
                        Text(f.label)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(isSelected ? LPColor.card : LPColor.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(isSelected ? LPColor.tasks : LPColor.card, in: Capsule())
                            .overlay { Capsule().strokeBorder(isSelected ? .clear : LPColor.cardStroke, lineWidth: 1) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 4)
        }
    }

    private var filterEmptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: filterEmptySymbol)
                .font(.largeTitle)
                .foregroundStyle(LPColor.tasks)
            Text(filterEmptyTitle)
                .font(.headline)
                .foregroundStyle(LPColor.textPrimary)
            Text(filterEmptyMessage)
                .font(.subheadline)
                .foregroundStyle(LPColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .lpStaggeredAppear(index: 0)
    }

    private var filterEmptySymbol: String {
        switch filter {
        case .inProgress: "clock"
        case .done: "checkmark.seal"
        case .todo, .all: "tray"
        }
    }

    private var filterEmptyTitle: String {
        switch filter {
        case .todo: "Nothing to do"
        case .inProgress: "Nothing in progress"
        case .done: "Nothing completed yet"
        case .all: "No tasks"
        }
    }

    private var filterEmptyMessage: String {
        switch filter {
        case .todo: "Add a task, or check the other tabs for tasks you've started or finished."
        case .inProgress: "Tap a task's status to move it here when you start working on it."
        case .done: "Complete a task to see it here."
        case .all: "Add a task to get started."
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
        HStack(alignment: .center, spacing: 12) {
            Button {
                withAnimation(LPMotion.snappy) {
                    item.toggleComplete()
                }
                if item.isCompleted { LPHaptics.success() }
                try? context.save()
            } label: {
                LPAnimatedCheckmark(
                    isOn: item.isCompleted,
                    tint: LPColor.money
                )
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
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        badges
                        dueLabel
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) { badges }
                        dueLabel
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .swipeActions(edge: .leading) {
            if item.status == .todo {
                Button { setStatus(.inProgress) } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .tint(TodoStatus.inProgress.color)
            } else if item.status == .inProgress {
                Button { setStatus(.todo) } label: {
                    Label(TodoStatus.todo.label, systemImage: "arrow.uturn.backward")
                }
                .tint(LPColor.tasks)
            }
        }
    }

    @ViewBuilder
    private var badges: some View {
        Menu {
            Picker("Status", selection: Binding(get: { item.status }, set: { setStatus($0) })) {
                ForEach(TodoStatus.allCases) { status in
                    Label(status.label, systemImage: status.symbol).tag(status)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(item.status.label)
                Image(systemName: "chevron.down")
                    .imageScale(.small)
            }
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(item.status.color.opacity(0.15), in: Capsule())
            .foregroundStyle(item.status.color)
            .fixedSize()
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Status: \(item.status.label)")

        PriorityBadge(priority: item.priority)
            .fixedSize()
    }

    @ViewBuilder
    private var dueLabel: some View {
        if let due = item.dueDate {
            Text(due, style: .date)
                .font(.caption2)
                .foregroundStyle(LPColor.textSecondary)
        }
    }

    private func setStatus(_ status: TodoStatus) {
        guard status != item.status else { return }
        withAnimation(LPMotion.snappy) {
            item.status = status
        }
        if status == .done { LPHaptics.success() } else { LPHaptics.lightTap() }
        try? context.save()
    }
}

private extension TodoStatus {
    var color: Color {
        switch self {
        case .todo: LPColor.textSecondary
        case .inProgress: LPColor.notes
        case .done: LPColor.money
        }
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
    @State private var status: TodoStatus

    private let onAdd: (TodoStatus) -> Void

    init(initialStatus: TodoStatus = .todo, onAdd: @escaping (TodoStatus) -> Void = { _ in }) {
        _status = State(initialValue: initialStatus)
        self.onAdd = onAdd
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Notes", text: $details, axis: .vertical)
                    .lineLimit(3...6)
                Picker("Status", selection: $status) {
                    ForEach(TodoStatus.allCases) { s in
                        Text(s.label).tag(s)
                    }
                }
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
            .navigationBarTitleDisplayMode(.inline)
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
                        item.status = status
                        context.insert(item)
                        onAdd(status)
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
    NavigationStack { TodoListView() }
        .modelContainer(LifePocketSchema.previewContainer)
}