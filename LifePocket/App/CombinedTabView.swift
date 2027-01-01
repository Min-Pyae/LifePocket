//
//  CombinedTabView.swift
//  LifePocket
//

import SwiftUI

/// One page inside a tab that hosts related features.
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
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var tabPill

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
            .sensoryFeedback(.selection, trigger: selection)
            .onChange(of: current.id) { _, _ in
                editMode?.wrappedValue = .inactive
            }
        }
    }

    private var switcher: some View {
        HStack(spacing: 4) {
            ForEach(pages) { page in
                tabButton(page)
            }
        }
        .padding(5)
        .background {
            Capsule(style: .continuous)
                .fill(LPColor.card)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(LPColor.cardStroke, lineWidth: 1)
                }
                .shadow(
                    color: Color.black.opacity(colorScheme == .light ? 0.06 : 0),
                    radius: 10,
                    y: 4
                )
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(title) sections")
    }

    private func tabButton(_ page: CombinedTabPage) -> some View {
        let isSelected = page.id == current.id
        return Button {
            guard !isSelected else { return }
            LPHaptics.lightTap()
            withAnimation(.smooth(duration: 0.28)) { selection = page.id }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: page.symbol)
                    .font(.subheadline.weight(.semibold))
                    .symbolVariant(isSelected ? .fill : .none)
                Text(page.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? page.area.accent : LPColor.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(page.area.accent.opacity(0.16))
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(page.area.accent.opacity(0.28), lineWidth: 1)
                        }
                        .matchedGeometryEffect(id: "tabPill", in: tabPill)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityLabel(page.title)
    }
}
