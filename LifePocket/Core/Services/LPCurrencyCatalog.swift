//
//  LPCurrencyCatalog.swift
//  LifePocket
//

import Foundation

enum LPCurrencyCatalog {
    struct Group: Identifiable {
        let id: String
        let title: String
        let codes: [String]
    }

    /// Groups sorted alphabetically by title, with currency codes sorted alphabetically inside each group.
    static let groups: [Group] = unsortedGroups
        .map { Group(id: $0.id, title: $0.title, codes: $0.codes.sorted()) }
        .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }

    private static let unsortedGroups: [Group] = [
        Group(
            id: "sea",
            title: "Southeast Asia",
            codes: ["MMK", "THB", "SGD", "MYR", "VND", "IDR", "PHP", "BND", "KHR", "LAK"]
        ),
        Group(
            id: "east-asia",
            title: "East Asia",
            codes: ["TWD", "HKD", "CNY", "JPY", "KRW", "MOP"]
        ),
        Group(
            id: "south-asia",
            title: "South Asia",
            codes: ["INR", "PKR", "BDT", "LKR", "NPR", "MVR"]
        ),
        Group(
            id: "americas",
            title: "Americas",
            codes: ["USD", "CAD", "MXN", "BRL", "ARS", "CLP", "COP", "PEN"]
        ),
        Group(
            id: "europe",
            title: "Europe",
            codes: ["EUR", "GBP", "CHF", "PLN", "SEK", "NOK", "DKK", "CZK", "HUF", "RON", "TRY", "RUB", "UAH"]
        ),
        Group(
            id: "mea",
            title: "Middle East & Africa",
            codes: ["AED", "SAR", "QAR", "KWD", "BHD", "OMR", "ILS", "EGP", "ZAR", "NGN", "KES", "GHS"]
        ),
        Group(
            id: "oceania",
            title: "Oceania",
            codes: ["AUD", "NZD"]
        ),
    ]

    static var supportedCurrencyCodes: [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for group in groups {
            for code in group.codes where seen.insert(code).inserted {
                ordered.append(code)
            }
        }
        return ordered
    }

    static func localizedName(for code: String, locale: Locale = .current) -> String {
        locale.localizedString(forCurrencyCode: code) ?? code
    }

    static func label(for code: String, locale: Locale = .current) -> String {
        "\(code) · \(localizedName(for: code, locale: locale))"
    }

    static func group(containing code: String) -> Group? {
        groups.first { $0.codes.contains(code) }
    }
}