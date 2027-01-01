//
//  LPTheme.swift
//  LifePocket
//

import SwiftUI
import UIKit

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
    case mental
    case goals
    case affirmations
    case calendar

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
        case .mental: LPColor.coral
        case .goals: LPColor.money
        case .affirmations: LPColor.notes
        case .calendar: LPColor.brand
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
        case .reading: "Bookshelf"
        case .money: "Finance"
        case .mental: "Meditation"
        case .goals: "Goals"
        case .affirmations: "Affirmations"
        case .calendar: "Calendar"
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
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""
    var alwaysFilled = false

    var body: some View {
        let isDefault = LPWallpaper.stored(raw) == .none
        let color = isDefault ? LPBackgroundColor.stored(colorRaw).color : (alwaysFilled ? LPColor.background : .clear)
        color.ignoresSafeArea()
    }
}

private struct LPNavigationBarStyle: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue
    @AppStorage(PreferencesStorageKey.backgroundColor) private var colorRaw = ""

    func body(content: Content) -> some View {
        let active = LPWallpaper.stored(raw) != .none
        content
            .toolbarBackground(active ? Color.clear : LPBackgroundColor.stored(colorRaw).color, for: .navigationBar)
            .toolbarColorScheme(active ? .dark : nil, for: .navigationBar)
            .toolbarColorScheme(active ? .dark : nil, for: .tabBar)
    }
}

private struct LPWallpaperBarsStyle: ViewModifier {
    @AppStorage(PreferencesStorageKey.wallpaper) private var raw = LPWallpaper.initial.rawValue

    func body(content: Content) -> some View {
        let scheme: ColorScheme? = LPWallpaper.stored(raw) == .none ? nil : .dark
        content
            .toolbarColorScheme(scheme, for: .navigationBar)
            .toolbarColorScheme(scheme, for: .tabBar)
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

    func lpWallpaperBars() -> some View {
        modifier(LPWallpaperBarsStyle())
    }

    func lpSkyNavigationBar() -> some View {
        modifier(LPNavigationBarStyle())
    }
}

// MARK: - Shared UI

/// Circular add control floated above the tab bar, trailing edge (same placement as Focus).
struct LPFloatingAddButton: View {
    let color: Color
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button {
            LPHaptics.lightTap()
            action()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(LPColor.card)
                .frame(width: 52, height: 52)
                .background(color, in: Circle())
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
                .contentShape(Circle())
        }
        .buttonStyle(.lpPressable)
        .accessibilityLabel(accessibilityLabel)
    }
}

extension View {
    func lpFloatingAddButton(color: Color, label: String, action: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, alignment: .trailing, spacing: 0) {
            LPFloatingAddButton(color: color, accessibilityLabel: label, action: action)
                .padding(.trailing, 20)
                .padding(.bottom, 12)
        }
    }

    func lpFloatingAddButton(area: LPArea, label: String, action: @escaping () -> Void) -> some View {
        lpFloatingAddButton(color: area.accent, label: label, action: action)
    }
}

/// Toggles list edit mode (delete, and reorder when the list supports it). Trailing toolbar, before +.
struct LPListEditToolbarButton: View {
    @Environment(\.editMode) private var editMode

    private var isActive: Bool { editMode?.wrappedValue == .active }

    var body: some View {
        Button {
            LPHaptics.lightTap()
            withAnimation(.smooth) {
                editMode?.wrappedValue = isActive ? .inactive : .active
            }
        } label: {
            Image(systemName: isActive ? "checkmark" : "pencil")
        }
        .accessibilityLabel(isActive ? "Done editing" : "Edit")
    }
}

typealias LPReorderToolbarButton = LPListEditToolbarButton

extension View {
    /// Leaves edit mode when this screen appears or when the list has no editable rows.
    func lpListEditLifecycle(listIsEmpty: Bool) -> some View {
        modifier(LPListEditLifecycleModifier(listIsEmpty: listIsEmpty))
    }

}

extension DynamicViewContent {
    @ViewBuilder
    func lpListMoveIfEnabled(
        _ enabled: Bool,
        perform: @escaping (IndexSet, Int) -> Void
    ) -> some View {
        if enabled {
            onMove(perform: perform)
        } else {
            self
        }
    }
}

private struct LPListEditLifecycleModifier: ViewModifier {
    @Environment(\.editMode) private var editMode
    let listIsEmpty: Bool

    private func leaveEditMode() {
        guard editMode?.wrappedValue == .active else { return }
        editMode?.wrappedValue = .inactive
    }

    func body(content: Content) -> some View {
        content
            .onAppear(perform: leaveEditMode)
            .onChange(of: listIsEmpty) { _, empty in
                guard empty else { return }
                DispatchQueue.main.async(execute: leaveEditMode)
            }
    }
}

enum LPEditing {
    private final class TapTarget: NSObject {
        static let shared = TapTarget()

        @objc func dismissKeyboard() {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }

    private static weak var tapRecognizer: UITapGestureRecognizer?
    private static weak var tapWindow: UIWindow?

    static func beginTapToDismissKeyboard() {
        guard tapRecognizer == nil else { return }
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) else { return }
        let tap = UITapGestureRecognizer(target: TapTarget.shared, action: #selector(TapTarget.dismissKeyboard))
        tap.cancelsTouchesInView = false
        window.addGestureRecognizer(tap)
        tapRecognizer = tap
        tapWindow = window
    }

    static func endTapToDismissKeyboard() {
        if let tap = tapRecognizer, let window = tapWindow {
            window.removeGestureRecognizer(tap)
        }
        tapRecognizer = nil
        tapWindow = nil
    }
}

extension View {
    /// Dismisses the keyboard when the user taps anywhere in the window (controls still receive taps).
    func lpTapAnywhereDismissesKeyboard() -> some View {
        onAppear { LPEditing.beginTapToDismissKeyboard() }
            .onDisappear { LPEditing.endTapToDismissKeyboard() }
    }
}

struct LPEmptyState: View {
    let symbol: String
    let title: String
    let message: String
    var area: LPArea = .home
    var actionTitle: String?
    var action: (() -> Void)?
    /// Set when the card already sits inside a scrolling list.
    var isInline = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// iPhone in landscape, where a tall square card doesn't fit.
    private var isCompact: Bool { verticalSizeClass == .compact }

    static func search(_ text: String, area: LPArea, isInline: Bool = false) -> LPEmptyState {
        LPEmptyState(
            symbol: "magnifyingglass",
            title: "No results",
            message: "Nothing matches “\(text)”. Try a different search.",
            area: area,
            isInline: isInline
        )
    }

    var body: some View {
        if isInline {
            card
        } else {
            GeometryReader { proxy in
                ScrollView {
                    card
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let layout = isCompact
            ? AnyLayout(HStackLayout(spacing: 24))
            : AnyLayout(VStackLayout(spacing: 20))
        return layout {
            LPAnimatedEmptyIcon(symbol: symbol, tint: area.accent)
                .frame(height: 56)
            VStack(alignment: isCompact ? .leading : .center, spacing: isCompact ? 14 : 20) {
                VStack(alignment: isCompact ? .leading : .center, spacing: isCompact ? 6 : 8) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(LPColor.textPrimary)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(LPColor.textSecondary)
                        .lineLimit(5)
                }
                .multilineTextAlignment(isCompact ? .leading : .center)
                .fixedSize(horizontal: false, vertical: true)

                if let actionTitle, let action {
                    Button(action: action) {
                        Label(actionTitle, systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LPColor.card)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(area.accent, in: Capsule())
                    }
                    .buttonStyle(.lpPressable)
                }
            }
        }
        .padding(isCompact ? 20 : 24)
        .frame(maxWidth: isCompact ? 480 : 280, minHeight: isCompact ? nil : 280)
        .background(LPColor.card, in: shape)
        .overlay { shape.strokeBorder(LPColor.cardStroke, lineWidth: 1) }
        .shadow(color: .black.opacity(colorScheme == .light ? 0.06 : 0), radius: 10, y: 4)
        .padding(.horizontal, 24)
        .padding(.vertical, isCompact ? 12 : 24)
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