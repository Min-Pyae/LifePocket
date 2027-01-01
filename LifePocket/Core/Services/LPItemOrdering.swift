//
//  LPItemOrdering.swift
//  LifePocket
//

import Foundation

enum LPItemOrdering {
    /// Reorders `items` and writes contiguous `sortOrder` values (0 = top).
    static func applyMove<T>(
        to items: [T],
        fromOffsets: IndexSet,
        toOffset: Int,
        order: ReferenceWritableKeyPath<T, Int>
    ) {
        var ordered = items
        move(&ordered, fromOffsets: fromOffsets, toOffset: toOffset)
        for (index, item) in ordered.enumerated() {
            item[keyPath: order] = index
        }
    }

    static func move<T>(_ items: inout [T], fromOffsets: IndexSet, toOffset: Int) {
        guard !fromOffsets.isEmpty else { return }
        let picked = fromOffsets.sorted().map { items[$0] }
        for index in fromOffsets.sorted(by: >) {
            items.remove(at: index)
        }
        var destination = toOffset
        for index in fromOffsets where index < toOffset {
            destination -= 1
        }
        items.insert(contentsOf: picked, at: destination)
    }

    /// Inserts new items at the top of a manually sorted list.
    static func nextSortOrder<T>(among items: [T], order: KeyPath<T, Int>) -> Int {
        (items.map { $0[keyPath: order] }.min() ?? 0) - 1
    }

    static func nextSortOrderAtEnd<T>(among items: [T], order: KeyPath<T, Int>) -> Int {
        (items.map { $0[keyPath: order] }.max() ?? -1) + 1
    }
}