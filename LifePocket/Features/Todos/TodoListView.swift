//
//  TodoListView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct TodoListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.sortOrder) private var todos: [TodoItem]
    @AppStorage("lp.todos.sort") private var sortRaw = TodoSort.manual.rawValue
    @State private var showingAdd = false
    @State private var editingItem: TodoItem?
    @State private var filter: TodoFilter = .all
    @State private var listEditMode: EditMode = .inactive

    private enum TodoSort: String, CaseIterable, Identifiable {
        case manual = "My order"
        case createdNewest = "Newest first"
        case createdOldest = "Oldest first"
        case priority = "Priority"
        case dueDate = "Due date"
        var id: String { rawValue }
    }

    private var sort: TodoSort { TodoSort(rawValue: sortRaw) ?? .manual }
    private var canReorder: Bool { sort == .manual }
    private var listIsEmpty: Bool { todos.isEmpty || filtered.isEmpty }
    private var isListEditing: Bool { listEditMode == .active }
    private var showTasksList: Bool { !todos.isEmpty && !filtered.isEmpty }

    private var tasksList: some View {
        List {
            Section {
                ForEach(filtered) { item in
                    TodoRow(item: item) {
                        guard !isListEditing else { return }
                        editingItem = item
                    }
                    .listRowBackground(LPColor.card)
                }
                .onDelete(perform: delete)
                .lpListMoveIfEnabled(canReorder, perform: move)
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 12, for: .scrollContent)
        .lpListSurface()
    }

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
        let matches: [TodoItem] = {
            guard let status = filter.status else { return todos }
            return todos.filter { $0.status == status }
        }()
        switch sort {
        case .manual:
            return matches
        case .createdNewest:
            return matches.sorted { $0.createdAt > $1.createdAt }
        case .createdOldest:
            return matches.sorted { $0.createdAt < $1.createdAt }
        case .priority:
            return matches.sorted {
                if $0.priorityRaw != $1.priorityRaw { return $0.priorityRaw > $1.priorityRaw }
                return $0.sortOrder < $1.sortOrder
            }
        case .dueDate:
            return matches.sorted {
                switch ($0.dueDate, $1.dueDate) {
                case let (l?, r?): return l < r
                case (nil, _?): return false
                case (_?, nil): return true
                default: return $0.sortOrder < $1.sortOrder
                }
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !todos.isEmpty {
                filterChips
            }

            ZStack {
                tasksList
                    .opacity(showTasksList ? 1 : 0)
                    .allowsHitTesting(showTasksList)
                    .accessibilityHidden(!showTasksList)

                if todos.isEmpty {
                    LPEmptyState(
                        symbol: "checklist",
                        title: "No tasks yet",
                        message: "Capture what matters today.",
                        area: .tasks
                    )
                } else if filtered.isEmpty {
                    filterEmptyState
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .lpScreenBackground(.embedded)
        .toolbar {
            if !todos.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort by", selection: $sortRaw) {
                            ForEach(TodoSort.allCases) { option in
                                Text(option.rawValue).tag(option.rawValue)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .accessibilityLabel("Sort tasks")
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !listIsEmpty {
                    LPListEditToolbarButton()
                }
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
        .sheet(item: $editingItem) { TodoEditorSheet(item: $0) }
        .environment(\.editMode, $listEditMode)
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
        LPEmptyState(symbol: filterEmptySymbol, title: filterEmptyTitle, message: filterEmptyMessage, area: .tasks)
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
        listEditMode = .inactive

        let toDelete = offsets.map { filtered[$0] }
        for item in toDelete {
            context.delete(item)
        }
        try? context.save()
    }

    private func move(from source: IndexSet, to destination: Int) {
        guard canReorder else { return }
        LPItemOrdering.applyMove(to: filtered, fromOffsets: source, toOffset: destination, order: \.sortOrder)
        try? context.save()
    }
}

private struct TodoRow: View {
    @Environment(\.modelContext) private var context
    @Bindable var item: TodoItem
    let onEdit: () -> Void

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
            .contentShape(Rectangle())
            .onTapGesture(perform: onEdit)
            .accessibilityAction(named: "Edit", onEdit)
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

    @State private var title: String
    @State private var details: String
    @State private var priority: TodoPriority
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var status: TodoStatus
    @State private var showsTitleError = false
    @FocusState private var titleFocused: Bool

    private let item: TodoItem?
    private let onAdd: (TodoStatus) -> Void

    init(item: TodoItem? = nil, initialStatus: TodoStatus = .todo, onAdd: @escaping (TodoStatus) -> Void = { _ in }) {
        self.item = item
        self.onAdd = onAdd
        _title = State(initialValue: item?.title ?? "")
        _details = State(initialValue: item?.details ?? "")
        _priority = State(initialValue: item?.priority ?? .medium)
        _hasDueDate = State(initialValue: item?.dueDate != nil)
        _dueDate = State(initialValue: item?.dueDate ?? Date())
        _status = State(initialValue: item?.status ?? initialStatus)
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .focused($titleFocused)
                        .onChange(of: title) { _, _ in
                            if !trimmedTitle.isEmpty { showsTitleError = false }
                        }
                } footer: {
                    if showsTitleError {
                        Label("Title is required", systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    TextField("Notes (optional)", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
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
                        LPDatePicker("Due", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .animation(.smooth(duration: 0.2), value: showsTitleError)
            .navigationTitle(item == nil ? "New Task" : "Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(item == nil ? "Add" : "Save", action: save)
                }
            }
            .lpAreaAccent(.tasks)
        }
        .presentationDetents([.large])
    }

    private func save() {
        guard !trimmedTitle.isEmpty else {
            showsTitleError = true
            titleFocused = true
            AccessibilityNotification.Announcement("Title is required").post()
            return
        }
        let target = item ?? TodoItem(title: trimmedTitle)
        target.title = trimmedTitle
        target.details = details.trimmingCharacters(in: .whitespacesAndNewlines)
        target.priority = priority
        target.dueDate = hasDueDate ? dueDate : nil
        target.status = status
        if item == nil {
            let existing = (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
            target.sortOrder = LPItemOrdering.nextSortOrder(among: existing, order: \.sortOrder)
            context.insert(target)
            onAdd(status)
        }
        try? context.save()
        dismiss()
    }
}

#Preview {
    NavigationStack { TodoListView() }
        .modelContainer(LifePocketSchema.previewContainer)
}