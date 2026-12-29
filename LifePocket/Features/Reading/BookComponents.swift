//
//  BookComponents.swift
//  LifePocket
//

import SwiftUI

enum BookCoverPalette {
    static let colors: [(name: String, color: Color)] = [
        ("Forest", Color(red: 0.16, green: 0.40, blue: 0.36)),
        ("Navy", Color(red: 0.20, green: 0.29, blue: 0.50)),
        ("Plum", Color(red: 0.42, green: 0.27, blue: 0.55)),
        ("Brick", Color(red: 0.70, green: 0.30, blue: 0.25)),
        ("Ochre", Color(red: 0.72, green: 0.48, blue: 0.16)),
        ("Berry", Color(red: 0.64, green: 0.27, blue: 0.42)),
        ("Olive", Color(red: 0.36, green: 0.45, blue: 0.22)),
        ("Charcoal", Color(red: 0.28, green: 0.30, blue: 0.34)),
    ]

    static func color(_ index: Int) -> Color {
        colors[((index % colors.count) + colors.count) % colors.count].color
    }
}

/// A generated book cover with a spine and serif title.
struct BookCover: View {
    let title: String
    let author: String
    let colorIndex: Int
    var width: CGFloat = 110

    private var height: CGFloat { width * 1.48 }
    private var isCompact: Bool { width < 80 }
    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: width * 0.03,
            bottomLeadingRadius: width * 0.03,
            bottomTrailingRadius: width * 0.08,
            topTrailingRadius: width * 0.08,
            style: .continuous
        )
    }

    var body: some View {
        let base = BookCoverPalette.color(colorIndex)
        ZStack(alignment: .leading) {
            base
            LinearGradient(colors: [.white.opacity(0.14), .clear, .black.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Rectangle()
                .fill(.black.opacity(0.2))
                .frame(width: width * 0.08)
                .overlay(alignment: .trailing) {
                    Rectangle().fill(.white.opacity(0.18)).frame(width: 1)
                }

            Group {
                if isCompact {
                    Text(title.first.map { String($0).uppercased() } ?? "?")
                        .font(.system(size: width * 0.46, weight: .semibold, design: .serif))
                } else {
                    VStack(spacing: width * 0.07) {
                        Text(title.isEmpty ? "Untitled" : title)
                            .font(.system(size: width * 0.135, weight: .semibold, design: .serif))
                            .lineLimit(4)
                            .minimumScaleFactor(0.7)
                        Rectangle()
                            .fill(.white.opacity(0.5))
                            .frame(width: width * 0.22, height: 1)
                        if !author.isEmpty {
                            Text(author)
                                .font(.system(size: width * 0.09, weight: .medium))
                                .opacity(0.85)
                                .lineLimit(2)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, width * 0.09)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.leading, width * 0.08)
        }
        .frame(width: width, height: height)
        .clipShape(shape)
        .shadow(color: .black.opacity(0.2), radius: width * 0.05, x: width * 0.02, y: width * 0.03)
        .accessibilityHidden(true)
    }
}

extension BookCover {
    init(book: Book, width: CGFloat) {
        self.init(title: book.title, author: book.author, colorIndex: book.coverIndex, width: width)
    }
}

struct BookProgressBar: View {
    let progress: Double
    var color: Color = LPArea.reading.accent
    var height: CGFloat = 6

    var body: some View {
        Capsule()
            .fill(LPColor.cardStroke)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(color)
                        .frame(width: proxy.size.width * min(1, max(0, progress)))
                }
            }
            .frame(height: height)
            .animation(.smooth, value: progress)
            .accessibilityHidden(true)
    }
}

struct BookRating: View {
    let rating: Int
    var size: CGFloat = 12
    var onChange: ((Int) -> Void)?

    var body: some View {
        HStack(spacing: size * 0.3) {
            ForEach(1...5, id: \.self) { star in
                let icon = Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(star <= rating ? LPColor.notes : LPColor.textSecondary.opacity(0.5))
                if let onChange {
                    Button {
                        LPHaptics.lightTap()
                        onChange(star == rating ? 0 : star)
                    } label: {
                        icon.frame(minWidth: 36, minHeight: 36).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                } else {
                    icon
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rating")
        .accessibilityValue(rating == 0 ? "Not rated" : "\(rating) of 5 stars")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onChange?(min(5, rating + 1))
            case .decrement: onChange?(max(0, rating - 1))
            @unknown default: break
            }
        }
    }
}
