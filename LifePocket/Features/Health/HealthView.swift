//
//  HealthView.swift
//  LifePocket
//

import SwiftUI
import SwiftData

struct HealthView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \HealthMetric.date, order: .reverse) private var metrics: [HealthMetric]
    @State private var sheetKind: HealthMetricKind?

    private var todaySummary: [(HealthMetricKind, Double)] {
        let cal = Calendar.current
        return HealthMetricKind.allCases.map { kind in
            let total = metrics
                .filter { $0.kind == kind && cal.isDateInToday($0.date) }
                .reduce(0) { $0 + $1.value }
            return (kind, total)
        }
    }

    var body: some View {
        List {
            LPSection("Today") {
                ForEach(todaySummary, id: \.0) { kind, value in
                    Button {
                        sheetKind = kind
                    } label: {
                        HStack {
                            Label(kind.label, systemImage: kind.symbol)
                                .foregroundStyle(LPColor.health)
                            Spacer()
                            Text(summaryText(kind: kind, value: value))
                                .foregroundStyle(LPColor.textSecondary)
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(LPColor.health)
                        }
                    }
                    .listRowBackground(LPColor.card)
                }
            }

            if !metrics.isEmpty {
                LPSection("Log") {
                    ForEach(metrics.prefix(20)) { metric in
                        HStack {
                            Label(metric.kind.label, systemImage: metric.kind.symbol)
                                .foregroundStyle(LPColor.textPrimary)
                            Spacer()
                            Text(logLine(metric))
                                .foregroundStyle(LPColor.textSecondary)
                        }
                        .listRowBackground(LPColor.card)
                    }
                    .onDelete(perform: delete)
                }
            }
        }
        .listStyle(.insetGrouped)
        .lpListSurface()
        .lpScreenBackground()
        .lpPushedTitle("Health")
        .lpSkyNavigationBar()
        .sheet(item: $sheetKind) { kind in
            HealthLogSheet(kind: kind)
        }
        .lpAreaAccent(.health)
    }

    private func summaryText(kind: HealthMetricKind, value: Double) -> String {
        if value == 0 { return "Tap to log" }
        switch kind {
        case .mood: return String(format: "%.0f/5", value)
        default: return String(format: "%.0f %@", value, kind.unit)
        }
    }

    private func logLine(_ metric: HealthMetric) -> String {
        let value = metric.kind == .mood ? String(format: "%.0f/5", metric.value) : String(format: "%.0f", metric.value)
        return "\(value) · \(metric.date.formatted(date: .abbreviated, time: .shortened))"
    }

    private func delete(at offsets: IndexSet) {
        let slice = Array(metrics.prefix(20))
        for index in offsets {
            context.delete(slice[index])
        }
    }
}

private struct HealthLogSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let kind: HealthMetricKind
    @State private var value: Double = 1

    var body: some View {
        NavigationStack {
            Form {
                if kind == .mood {
                    Stepper("Mood: \(Int(value))/5", value: $value, in: 1...5, step: 1)
                } else {
                    Stepper("Amount: \(Int(value)) \(kind.unit)", value: $value, in: 1...20, step: 1)
                }
            }
            .navigationTitle(kind.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        context.insert(HealthMetric(kind: kind, value: value))
                        dismiss()
                    }
                }
            }
            .onAppear {
                value = kind == .mood ? 4 : (kind == .sleep ? 7 : 1)
            }
            .lpAreaAccent(.health)
        }
        .presentationDetents([.height(220)])
    }
}

#Preview {
    NavigationStack {
        HealthView()
    }
    .modelContainer(LifePocketSchema.previewContainer)
}