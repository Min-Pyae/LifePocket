//
//  FinanceView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct FinanceView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FinanceEntry.date, order: .reverse) private var entries: [FinanceEntry]
    @AppStorage(PreferencesStorageKey.currencyCode) private var currencyCode = PreferencesStore.defaultCurrencyCode
    @State private var showingAdd = false

    private var monthNet: Decimal {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        return entries.filter { $0.date >= start }.reduce(0) { $0 + $1.signedAmount }
    }

    var body: some View {
        Group {
            if entries.isEmpty {
                LPEmptyState(
                    symbol: "dollarsign.circle",
                    title: "No transactions",
                    message: "Log spending and income to see the month at a glance.",
                    area: .money
                )
            } else {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("This month")
                                .font(.subheadline)
                                .foregroundStyle(LPColor.textSecondary)
                            Text(monthNet, format: .currency(code: currencyCode))
                                .font(.title.weight(.bold))
                                .foregroundStyle(monthNet >= 0 ? LPColor.money : LPColor.coral)
                        }
                        .padding(.vertical, 8)
                        .listRowBackground(LPColor.card)
                    }

                    Section("Recent") {
                        ForEach(entries) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.title)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(LPColor.textPrimary)
                                    Text(entry.category)
                                        .font(.caption)
                                        .foregroundStyle(LPColor.textSecondary)
                                }
                                Spacer()
                                Text(entry.signedAmount, format: .currency(code: currencyCode))
                                    .foregroundStyle(entry.kind == .income ? LPColor.money : LPColor.textPrimary)
                            }
                            .listRowBackground(LPColor.card)
                        }
                        .onDelete(perform: delete)
                    }
                }
                .listStyle(.insetGrouped)
                .lpListSurface()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .lpScreenBackground()
        .navigationTitle("Finance")
        .lpSkyNavigationBar()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showingAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showingAdd) {
            FinanceEditorSheet()
        }
        .lpAreaAccent(.money)
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(entries[index])
        }
    }
}

struct FinanceEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var amountString = ""
    @State private var kind: FinanceKind = .expense
    @State private var category = "General"
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Amount", text: $amountString)
                    .keyboardType(.decimalPad)
                Picker("Type", selection: $kind) {
                    ForEach(FinanceKind.allCases) { k in
                        Text(k.label).tag(k)
                    }
                }
                .pickerStyle(.segmented)
                TextField("Category", text: $category)
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }
            .navigationTitle("Add entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let amount = Decimal(string: amountString.replacingOccurrences(of: ",", with: ".")),
                              !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        context.insert(FinanceEntry(title: title, amount: amount, kind: kind, category: category, date: date))
                        dismiss()
                    }
                }
            }
            .lpAreaAccent(.money)
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    NavigationStack {
        FinanceView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}