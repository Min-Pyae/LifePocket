//
//  LPDatePicker.swift
//  LifePocket
//

import SwiftUI

/// A date row that opens a calendar with a Done button. The system compact picker has no way to add one.
struct LPDatePicker<Label: View>: View {
    @Binding private var selection: Date
    private let latest: Date?
    private let components: DatePickerComponents
    private let title: String
    private let label: Label

    @State private var isPresented = false

    init(
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>? = nil,
        displayedComponents: DatePickerComponents = .date,
        title: String = "Date",
        @ViewBuilder label: () -> Label
    ) {
        _selection = selection
        latest = range?.upperBound
        components = displayedComponents
        self.title = title
        self.label = label()
    }

    private var includesTime: Bool { components.contains(.hourAndMinute) }

    private var valueText: String {
        selection.formatted(date: .abbreviated, time: includesTime ? .shortened : .omitted)
    }

    var body: some View {
        Button {
            isPresented = true
        } label: {
            HStack {
                label
                Spacer(minLength: 8)
                Text(valueText)
                    .foregroundStyle(LPColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemFill), in: Capsule())
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isPresented) {
            LPDatePickerSheet(title: title, initial: selection, latest: latest, includesTime: includesTime) {
                selection = $0
            }
        }
    }
}

extension LPDatePicker where Label == Text {
    init(
        _ title: String,
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>? = nil,
        displayedComponents: DatePickerComponents = .date
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, title: title) {
            Text(title)
        }
    }
}

private struct LPDatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let latest: Date?
    let includesTime: Bool
    let onDone: (Date) -> Void
    @State private var draft: Date

    init(title: String, initial: Date, latest: Date?, includesTime: Bool, onDone: @escaping (Date) -> Void) {
        self.title = title
        self.latest = latest
        self.includesTime = includesTime
        self.onDone = onDone
        _draft = State(initialValue: initial)
    }

    private var components: DatePickerComponents { includesTime ? [.date, .hourAndMinute] : .date }

    var body: some View {
        NavigationStack {
            ScrollView {
                Group {
                    if let latest {
                        DatePicker(title, selection: $draft, in: ...latest, displayedComponents: components)
                    } else {
                        DatePicker(title, selection: $draft, displayedComponents: components)
                    }
                }
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(.horizontal)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onDone(draft)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.height(includesTime ? 500 : 450), .large])
        .presentationBackground(LPColor.card)
    }
}
