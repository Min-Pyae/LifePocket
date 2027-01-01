//
//  ReadingListView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct ReadingListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Book.sortOrder) private var books: [Book]
    @AppStorage("lp.reading.yearlyGoal") private var yearlyGoal = 12

    @State private var shelf: BookStatus?
    @State private var sort: SortOrder = .recent
    @State private var search = ""
    @State private var showingAdd = false
    @State private var showingGoal = false
    @State private var selectedBook: Book?

    private enum SortOrder: String, CaseIterable, Identifiable {
        case manual = "My order"
        case recent = "Recently added"
        case title = "Title"
        case author = "Author"
        case rating = "Rating"
        var id: String { rawValue }
    }

    private var canReorder: Bool { sort == .manual && search.isEmpty }

    private var tint: Color { LPArea.reading.accent }
    private var isOverview: Bool { shelf == nil && search.isEmpty }
    private var reading: [Book] { books.filter { $0.status == .reading } }

    private var finishedThisYear: [Book] {
        books.filter { book in
            guard book.status == .finished, let date = book.finishedAt else { return false }
            return Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year)
        }
    }

    private var listed: [Book] {
        let matches = books.filter { book in
            if let shelf, book.status != shelf { return false }
            if isOverview { return book.status != .reading }
            guard !search.isEmpty else { return true }
            return [book.title, book.author, book.genre].contains { $0.localizedCaseInsensitiveContains(search) }
        }
        switch sort {
        case .manual:
            return matches.sorted { $0.sortOrder < $1.sortOrder }
        case .recent:
            return matches.sorted { $0.createdAt > $1.createdAt }
        case .title:
            return matches.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        case .author:
            return matches.sorted { $0.author.localizedStandardCompare($1.author) == .orderedAscending }
        case .rating:
            return matches.sorted { $0.rating > $1.rating }
        }
    }

    var body: some View {
        Group {
            if books.isEmpty {
                LPEmptyState(
                    symbol: "books.vertical",
                    title: "Your shelf is empty",
                    message: "Add the books you're reading and the ones you can't wait to start.",
                    area: .reading,
                    actionTitle: "Add your first book"
                ) { showingAdd = true }
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground()
        .lpPushedTitle("Bookshelf")
        .lpSkyNavigationBar()
        .searchable(text: $search, prompt: "Search title, author, or genre")
        .navigationDestination(item: $selectedBook) { BookDetailView(book: $0) }
        .toolbar {
            if !books.isEmpty {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if canReorder {
                        LPReorderToolbarButton()
                            .lpWallpaperText()
                    }
                    Menu {
                        Picker("Sort by", selection: $sort) {
                            ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down").lpWallpaperText()
                    }
                    .accessibilityLabel("Sort books")
                }
            }
        }
        .lpFloatingAddButton(area: .reading, label: "Add book") { showingAdd = true }
        .sheet(isPresented: $showingAdd) {
            BookEditorSheet(book: nil, initialStatus: shelf ?? .wantToRead)
        }
        .sheet(isPresented: $showingGoal) {
            ReadingGoalSheet(goal: $yearlyGoal)
        }
        .lpAreaAccent(.reading)
    }

    private var list: some View {
        List {
            if search.isEmpty {
                Section {
                    goalCard
                        .bareRow()
                    shelfPicker
                        .bareRow(vertical: 10)
                }
            }

            if isOverview, !reading.isEmpty {
                LPSection("Currently reading") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 16) {
                            ForEach(reading) { book in
                                Button { selectedBook = book } label: { shelfItem(book) }
                                    .buttonStyle(.lpPressable)
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 2)
                    }
                    .scrollClipDisabled()
                    .bareRow()
                }
            }

            if listed.isEmpty {
                if !search.isEmpty {
                    LPEmptyState.search(search, area: .reading, isInline: true)
                        .frame(maxWidth: .infinity)
                        .bareRow()
                } else if let shelf {
                    LPEmptyState(
                        symbol: shelf.symbol,
                        title: "Nothing here yet",
                        message: "Books on this shelf will show up here.",
                        area: .reading,
                        isInline: true
                    )
                    .frame(maxWidth: .infinity)
                    .bareRow()
                }
            } else {
                LPSection(isOverview ? "All books" : (shelf?.label ?? "Results")) {
                    ForEach(listed) { book in
                        Button { selectedBook = book } label: { BookRow(book: book) }
                            .listRowBackground(LPColor.card)
                            .swipeActions(edge: .leading) {
                                if book.status == .wantToRead {
                                    Button("Start", systemImage: "book.fill") { move(book, to: .reading) }
                                        .tint(tint)
                                } else if book.status == .reading {
                                    Button("Finish", systemImage: "checkmark") { move(book, to: .finished) }
                                        .tint(LPColor.money)
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    context.delete(book)
                                    try? context.save()
                                }
                            }
                    }
                    .onMove(perform: moveBooks)
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(16)
        .lpListSurface()
    }

    private var goalCard: some View {
        let done = finishedThisYear.count
        let pages = finishedThisYear.reduce(0) { $0 + $1.totalPages }
        let fraction = min(1, Double(done) / Double(max(1, yearlyGoal)))
        let year = String(Calendar.current.component(.year, from: Date()))

        return Button { showingGoal = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(tint.opacity(0.15), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(done)")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(LPColor.textPrimary)
                        .contentTransition(.numericText())
                }
                .frame(width: 68, height: 68)
                .animation(.smooth, value: fraction)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(year) reading goal")
                        .font(.headline)
                        .foregroundStyle(LPColor.textPrimary)
                    Text(done >= yearlyGoal ? "Goal reached. Happy reading!" : "\(done) of \(yearlyGoal) books finished")
                        .font(.subheadline)
                        .foregroundStyle(LPColor.textSecondary)
                    if pages > 0 {
                        Text("\(pages.formatted()) pages read")
                            .font(.caption)
                            .foregroundStyle(tint)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LPColor.textSecondary)
            }
            .lpCard()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Change your yearly goal")
    }

    private var shelfPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", count: books.count, value: nil)
                ForEach(BookStatus.allCases) { status in
                    chip(status.label, count: books.filter { $0.status == status }.count, value: status)
                }
            }
        }
        .scrollClipDisabled()
    }

    private func chip(_ title: String, count: Int, value: BookStatus?) -> some View {
        let isSelected = shelf == value
        return Button {
            LPHaptics.lightTap()
            withAnimation(.smooth(duration: 0.3)) { shelf = value }
        } label: {
            HStack(spacing: 5) {
                Text(title)
                Text("\(count)").opacity(0.7)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(isSelected ? LPColor.card : LPColor.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? tint : LPColor.card, in: Capsule())
            .overlay { Capsule().strokeBorder(isSelected ? .clear : LPColor.cardStroke, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func shelfItem(_ book: Book) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            BookCover(book: book, width: 110)
            if book.hasPages {
                BookProgressBar(progress: book.progress)
                    .padding(.top, 2)
                Text("\(book.progress.formatted(.percent.precision(.fractionLength(0)))) · \(book.pagesLeft) left")
                    .font(.caption)
                    .lpWallpaperText(LPColor.textSecondary)
                    .lineLimit(1)
            } else {
                Text("In progress")
                    .font(.caption)
                    .lpWallpaperText(LPColor.textSecondary)
            }
        }
        .frame(width: 110)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(book.hasPages ? "\(book.title), page \(book.currentPage) of \(book.totalPages)" : book.title)
    }

    private func move(_ book: Book, to status: BookStatus) {
        withAnimation(.smooth) { book.status = status }
        if status == .finished { LPHaptics.success() } else { LPHaptics.lightTap() }
        try? context.save()
    }

    private func moveBooks(from source: IndexSet, to destination: Int) {
        guard canReorder else { return }
        LPItemOrdering.applyMove(to: listed, fromOffsets: source, toOffset: destination, order: \.sortOrder)
        try? context.save()
    }
}

private extension View {
    func bareRow(vertical: CGFloat = 0) -> some View {
        listRowInsets(EdgeInsets(top: vertical == 0 ? 2 : vertical, leading: 0, bottom: 2, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

private struct BookRow: View {
    let book: Book

    var body: some View {
        HStack(spacing: 14) {
            BookCover(book: book, width: 46)
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.system(.body, design: .serif, weight: .semibold))
                    .foregroundStyle(LPColor.textPrimary)
                    .lineLimit(2)
                let byline = [book.author, book.genre].filter { !$0.isEmpty }.joined(separator: " · ")
                if !byline.isEmpty {
                    Text(byline)
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                        .lineLimit(1)
                }
                switch book.status {
                case .reading where book.hasPages:
                    HStack(spacing: 8) {
                        BookProgressBar(progress: book.progress, height: 5)
                        Text(book.progress, format: .percent.precision(.fractionLength(0)))
                            .font(.caption2.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(LPColor.textSecondary)
                    }
                    .padding(.top, 2)
                case .finished where book.rating > 0:
                    BookRating(rating: book.rating, size: 11)
                default:
                    HStack(spacing: 4) {
                        Image(systemName: book.status.symbol)
                        Text(book.status.label)
                    }
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(LPArea.reading.accent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(LPColor.textSecondary.opacity(0.6))
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private struct ReadingGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var goal: Int
    @State private var draft = 12

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 2) {
                    Text("\(draft)")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(LPColor.textPrimary)
                        .contentTransition(.numericText())
                    Text(draft == 1 ? "book this year" : "books this year")
                        .foregroundStyle(LPColor.textSecondary)
                }
                Slider(
                    value: Binding(get: { Double(draft) }, set: { draft = Int($0.rounded()) }),
                    in: 1...100
                )
                .accessibilityLabel("Yearly reading goal")
                .accessibilityValue("\(draft) books")
                HStack(spacing: 8) {
                    ForEach([6, 12, 24, 52], id: \.self) { preset in
                        Button {
                            withAnimation(.snappy) { draft = preset }
                        } label: {
                            Text("\(preset)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(draft == preset ? LPColor.card : LPArea.reading.accent)
                                .frame(maxWidth: .infinity, minHeight: 36)
                                .background(draft == preset ? LPArea.reading.accent : LPArea.reading.accent.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(24)
            .frame(maxHeight: .infinity)
            .lpScreenBackground(.plain)
            .navigationTitle("Reading Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        goal = draft
                        dismiss()
                    }
                }
            }
            .lpAreaAccent(.reading)
        }
        .presentationDetents([.height(340)])
        .onAppear { draft = goal }
    }
}

#Preview {
    NavigationStack {
        ReadingListView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}
