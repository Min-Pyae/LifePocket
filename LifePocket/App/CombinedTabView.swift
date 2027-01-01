//
//  CombinedTabView.swift
//  LifePocket
//

import SwiftUI

/// One page inside a tab that holds two related features.
struct CombinedTabPage: Identifiable {
    let title: String
    let symbol: String
    let area: LPArea
    let content: AnyView

    var id: String { title }

    init(_ title: String, symbol: String, area: LPArea, @ViewBuilder content: () -> some View) {
        self.title = title
        self.symbol = symbol
        self.area = area
        self.content = AnyView(content())
    }
}

/// Hosts related features in a single tab, with a switcher under the title.
struct CombinedTabView: View {
    let title: String
    let pages: [CombinedTabPage]

    @AppStorage private var selection: String
    @Environment(\.editMode) private var editMode
    @Namespace private var underline
    @AppStorage(PreferencesStorageKey.wallpaper) private var wallpaperRaw = LPWallpaper.initial.rawValue

    private var hasWallpaper: Bool { LPWallpaper.stored(wallpaperRaw) != .none }

    init(title: String, pages: [CombinedTabPage]) {
        self.title = title
        self.pages = pages
        _selection = AppStorage(wrappedValue: pages[0].id, "lp.tab.\(title.lowercased())")
    }

    private var current: CombinedTabPage {
        pages.first { $0.id == selection } ?? pages[0]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switcher
                current.content
                    .id(current.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .lpScreenBackground()
            .navigationTitle(title)
            .toolbarTitleDisplayMode(.inlineLarge)
            .lpSkyNavigationBar()
            .lpFocusButton()
            .onChange(of: current.id) { _, _ in
                editMode?.wrappedValue = .inactive
            }
        }
    }

    private var switcher: some View {
        HStack(spacing: 0) {
            ForEach(pages) { page in
                let isSelected = page.id == current.id
                Button {
                    guard !isSelected else { return }
                    LPHaptics.lightTap()
                    withAnimation(.smooth(duration: 0.25)) { selection = page.id }
                } label: {
                    VStack(spacing: 8) {
                        Label(page.title, systemImage: page.symbol)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isSelected ? page.area.accent : LPColor.textSecondary)
                        ZStack {
                            Capsule().fill(.clear)
                            if isSelected {
                                Capsule()
                                    .fill(page.area.accent)
                                    .matchedGeometryEffect(id: "underline", in: underline)
                            }
                        }
                        .frame(height: 3)
                    }
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, hasWallpaper ? 12 : 16)
        .padding(.bottom, hasWallpaper ? 6 : 0)
        .background(alignment: .bottom) { if !hasWallpaper { Divider() } }
        .lpWallpaperBacking(in: RoundedRectangle(cornerRadius: LPTheme.cornerRadius, style: .continuous))
        .padding(.horizontal, hasWallpaper ? 16 : 0)
        .padding(.bottom, hasWallpaper ? 8 : 0)
    }
}
