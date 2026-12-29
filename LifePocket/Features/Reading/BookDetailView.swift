//
//  BookDetailView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct BookDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let book: Book

    @State private var showingEditor = false
    @State private var showingPageEntry = false
    @State private var showingDelete = false
    @State private var pageEntry = ""
    @State private var sliderPage: Double?

    private var tint: Color { LPArea.reading.accent }
    private var shownPage: Int { sliderPage.map { Int($0) } ?? book.currentPage }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                progressCard
                if book.status == .finished { ratingCard }
                if !book.notes.isEmpty { notesCard }
                detailsCard
            }
            .padding()
            .animation(.smooth, value: book.status)
        }
        .background(alignment: .top) {
            LinearGradient(colors: [BookCoverPalette.color(book.coverIndex).opacity(0.28), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 420)
                .ignoresSafeArea()
        }
        .lpScreenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .lpWallpaperBars()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Edit", systemImage: "pencil") { showingEditor = true }
                    Picker("Shelf", selection: Binding(get: { book.status }, set: { move(to: $0) })) {
                        ForEach(BookStatus.allCases) { status in
                            Label(status.label, systemImage: status.symbol).tag(status)
                        }
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) { showingDelete = true }
                } label: {
                    Image(systemName: "ellipsis.circle").lpWallpaperText()
                }
                .accessibilityLabel("Book options")
            }
        }
        .sheet(isPresented: $showingEditor) {
            BookEditorSheet(book: book)
        }
        .alert("Update progress", isPresented: $showingPageEntry) {
            TextField("Page", text: $pageEntry)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                if let page = Int(pageEntry) { setPage(page) }
            }
        } message: {
            Text("Enter the page you're on, out of \(book.totalPages).")
        }
        .confirmationDialog("Delete this book?", isPresented: $showingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                let doomed = book
                let context = context
                dismiss()
                // Wait for the pop animation so this view never reads a deleted model.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    context.delete(doomed)
                    try? context.save()
                }
            }
        }
        .lpAreaAccent(.reading)
    }

    private var header: some View {
        VStack(spacing: 8) {
            BookCover(book: book, width: 150)
                .padding(.bottom, 12)
            Text(book.title)
                .font(.system(.title2, design: .serif, weight: .bold))
                .lpWallpaperText(LPColor.textPrimary)
            if !book.author.isEmpty {
                Text(book.author)
                    .font(.subheadline)
                    .lpWallpaperText(LPColor.textSecondary)
            }
            Label(book.status.label, systemImage: book.status.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(tint.opacity(0.14), in: Capsule())
                .lpWallpaperBacking(in: Capsule())
                .padding(.top, 4)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var progressCard: some View {
        switch book.status {
        case .wantToRead:
            primaryButton("Start reading", symbol: "book.fill") { move(to: .reading) }
        case .reading:
            VStack(alignment: .leading, spacing: 14) {
                if book.hasPages {
                    let fraction = Double(shownPage) / Double(book.totalPages)
                    HStack(alignment: .firstTextBaseline) {
                        Text(fraction, format: .percent.precision(.fractionLength(0)))
                            .font(.title.weight(.bold))
                            .monospacedDigit()
                        Spacer()
                        Button {
                            pageEntry = String(book.currentPage)
                            showingPageEntry = true
                        } label: {
                            Label("Page \(shownPage) of \(book.totalPages)", systemImage: "pencil")
                                .font(.subheadline.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(tint)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Enter a page number")
                    }
                    Slider(
                        value: Binding(
                            get: { Double(shownPage) },
                            set: { value in
                                let page = Int(value.rounded())
                                // Hold off on the last page until release so dragging there doesn't finish the book.
                                if page >= book.totalPages {
                                    sliderPage = Double(page)
                                } else {
                                    sliderPage = nil
                                    book.currentPage = page
                                }
                            }
                        ),
                        in: 0...Double(book.totalPages)
                    ) { editing in
                        guard !editing else { return }
                        if let page = sliderPage {
                            sliderPage = nil
                            setPage(Int(page))
                        } else {
                            try? context.save()
                        }
                    }
                    .accessibilityLabel("Reading progress")
                    .accessibilityValue("Page \(shownPage)")
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: setPage(book.currentPage + 10)
                        case .decrement: setPage(book.currentPage - 10)
                        @unknown default: break
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach([5, 10, 25], id: \.self) { step in
                            Button {
                                setPage(book.currentPage + step)
                            } label: {
                                Text("+\(step)")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(tint)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .background(tint.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.lpPressable)
                            .accessibilityLabel("Add \(step) pages")
                        }
                    }
                    Text(book.pagesLeft == 1 ? "1 page to go" : "\(book.pagesLeft) pages to go")
                        .font(.caption)
                        .foregroundStyle(LPColor.textSecondary)
                        .frame(maxWidth: .infinity)
                } else {
                    Button {
                        showingEditor = true
                    } label: {
                        Label("Add a page count to track progress", systemImage: "plus.circle")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(tint)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
                primaryButton("Mark as finished", symbol: "checkmark") { move(to: .finished) }
            }
            .lpCard()
        case .finished:
            EmptyView()
        }
    }

    private var ratingCard: some View {
        VStack(spacing: 6) {
            Text(book.rating == 0 ? "How was it?" : "Your rating")
                .font(.headline)
            BookRating(rating: book.rating, size: 26) { rating in
                book.rating = rating
                try? context.save()
            }
        }
        .frame(maxWidth: .infinity)
        .lpCard()
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Notes & quotes", systemImage: "quote.opening")
                .font(.headline)
                .foregroundStyle(tint)
            Text(book.notes)
                .font(.system(.body, design: .serif))
                .lineSpacing(4)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lpCard()
    }

    @ViewBuilder
    private var detailsCard: some View {
        let rows = detailRows
        if !rows.isEmpty || book.startedAt != nil {
            VStack(spacing: 12) {
                ForEach(rows, id: \.0) { row in
                    detailRow(row.0, row.1)
                }
                if let started = book.startedAt {
                    LPDatePicker(
                        selection: Binding(
                            get: { book.startedAt ?? started },
                            set: {
                                book.startedAt = $0
                                try? context.save()
                            }
                        ),
                        in: ...max(started, book.finishedAt ?? Date()),
                        displayedComponents: .date,
                        title: "Start date"
                    ) {
                        Text("Started").foregroundStyle(LPColor.textSecondary)
                    }
                    .font(.subheadline)
                }
                if let finished = book.finishedAt {
                    detailRow("Finished", finished.formatted(date: .abbreviated, time: .omitted))
                }
            }
            .lpCard()
        }
    }

    private var detailRows: [(String, String)] {
        var rows: [(String, String)] = []
        if !book.genre.isEmpty { rows.append(("Genre", book.genre)) }
        if book.hasPages { rows.append(("Pages", "\(book.totalPages)")) }
        return rows
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(LPColor.textSecondary)
            Spacer()
            Text(value).foregroundStyle(LPColor.textPrimary)
        }
        .font(.subheadline)
    }

    private func primaryButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(LPColor.card)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(tint, in: RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous))
        }
        .buttonStyle(.lpPressable)
    }

    private func move(to status: BookStatus) {
        withAnimation(.smooth) { book.status = status }
        if status == .finished { LPHaptics.success() } else { LPHaptics.lightTap() }
        try? context.save()
    }

    private func setPage(_ page: Int) {
        withAnimation(.smooth) { book.updateProgress(to: page) }
        if book.status == .finished { LPHaptics.success() } else { LPHaptics.lightTap() }
        try? context.save()
    }
}
