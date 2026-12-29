//
//  LPTheme.swift
//  LifePocket
//

import SwiftUI

// MARK: - Palette (asset catalog, light + dark)

enum LPColor {
    static let brand = Color("LPBrandTeal")
    static let coral = Color("LPBrandCoral")
    static let background = Color("LPBackground")
    static let card = Color("LPCard")
    static let cardStroke = Color("LPCardStroke")
    static let textPrimary = Color("LPTextPrimary")
    static let textSecondary = Color("LPTextSecondary")

    static let habits = Color("LPAccentHabits")
    static let money = Color("LPAccentMoney")
    static let health = Color("LPAccentHealth")
    static let tasks = Color("LPAccentTasks")
    static let notes = Color("LPAccentNotes")
}

/// Feature areas — each tab / module gets a recognizable accent.
enum LPArea: String, CaseIterable, Identifiable {
    case home
    case tasks
    case habits
    case focus
    case life
    case journal
    case notes
    case reading
    case money
    case health
    case mental
    case goals
    case affirmations
    case review

    var id: String { rawValue }

    var accent: Color {
        switch self {
        case .home, .focus, .life: LPColor.brand
        case .tasks: LPColor.tasks
        case .habits: LPColor.habits
        case .journal: LPColor.coral
        case .notes: LPColor.notes
        case .reading: LPColor.habits
        case .money: LPColor.money
        case .health: LPColor.health
        case .mental: LPColor.coral
        case .goals: LPColor.money
        case .affirmations: LPColor.notes
        case .review: LPColor.brand
        }
    }

    var title: String {
        switch self {
        case .home: "Home"
        case .tasks: "Tasks"
        case .habits: "Habits"
        case .focus: "Focus"
        case .life: "Growth"
        case .journal: "Journal"
        case .notes: "Notes"
        case .reading: "Reading List"
        case .money: "Finance"
        case .health: "Health"
        case .mental: "Meditation"
        case .goals: "Goals"
        case .affirmations: "Affirmations"
        case .review: "Weekly Review"
        }
    }
}

enum LPTheme {
    static let cornerRadius: CGFloat = 14
    static let cardPadding: CGFloat = 16

    /// User-selectable swatches when creating habits (maps to brand palette).
    static let habitPalette = ["violet", "money", "rose", "teal", "coral", "tasks"]

    static func habitColor(_ name: String) -> Color {
        switch name {
        case "violet", "purple": LPColor.habits
        case "money", "mint", "green": LPColor.money
        case "rose", "pink": LPColor.health
        case "teal", "indigo", "brand": LPColor.brand
        case "coral", "orange": LPColor.coral
        case "tasks": LPColor.tasks
        default: LPColor.habits
        }
    }

    static func habitDisplayName(_ name: String) -> String {
        switch name {
        case "violet": "Violet"
        case "money": "Green"
        case "rose": "Rose"
        case "teal": "Teal"
        case "coral": "Coral"
        case "tasks": "Slate"
        default: name.capitalized
        }
    }
}

// MARK: - View modifiers

struct LPCardStyle: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(LPTheme.cardPadding)
            .background(LPColor.card, in: RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous)
                    .strokeBorder(LPColor.cardStroke, lineWidth: 1)
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .light ? 0.06 : 0),
                radius: 10,
                x: 0,
                y: 4
            )
    }
}

struct LPScreenBackground: ViewModifier {
    var style: LPBackgroundStyle = .screen

    func body(content: Content) -> some View {
        content
            .background {
                switch style {
                case .screen: LPWallpaperBackground()
                case .plain: LPEmbeddedBackground(alwaysFilled: true)
                case .embedded: LPEmbeddedBackground()
                }
            }
            .foregroundStyle(LPColor.textPrimary)
    }
}

enum LPBackgroundStyle {
    case screen
    /// Always the plain theme color.
    case plain
    /// Sits inside a parent that already draws the wallpaper.
    case embedded
}

private struct LPEmbeddedBackground: View {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = ""
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""
    var alwaysFilled = false

    var body: some View {
        let isDefault = LPWallpaper.stored(raw) == .none
        let color = isDefault ? LPBackgroundColor.stored(colorRaw).color : (alwaysFilled ? LPColor.background : .clear)
        color.ignoresSafeArea()
    }
}

private struct LPNavigationBarStyle: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = ""
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""

    func body(content: Content) -> some View {
        content.toolbarBackground(LPWallpaper.stored(raw) == .none ? LPBackgroundColor.stored(colorRaw).color : Color.clear, for: .navigationBar)
    }
}

struct LPAreaAccent: ViewModifier {
    let area: LPArea

    func body(content: Content) -> some View {
        content
            .tint(area.accent)
    }
}

extension View {
    func lpCard() -> some View {
        modifier(LPCardStyle())
    }

    func lpScreenBackground(_ style: LPBackgroundStyle = .screen) -> some View {
        modifier(LPScreenBackground(style: style))
    }

    func lpAreaAccent(_ area: LPArea) -> some View {
        modifier(LPAreaAccent(area: area))
    }

    /// Lists and grouped surfaces that should match the warm/dark app background.
    func lpListSurface() -> some View {
        scrollContentBackground(.hidden)
            .background { LPEmbeddedBackground() }
    }

    func lpSkyNavigationBar() -> some View {
        modifier(LPNavigationBarStyle())
    }
}

// MARK: - Shared UI

struct LPEmptyState: View {
    let symbol: String
    let title: String
    let message: String
    var area: LPArea = .home

    var body: some View {
        VStack(spacing: 16) {
            LPAnimatedEmptyIcon(symbol: symbol, tint: area.accent)
            VStack(spacing: 6) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(LPColor.textPrimary)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(32)
        .lpStaggeredAppear(index: 0)
    }
}

struct LPAreaHeader: View {
    let area: LPArea
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(area.accent)
                .frame(width: 4, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(area.title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(LPColor.textSecondary)
            }
            Spacer()
        }
    }
}