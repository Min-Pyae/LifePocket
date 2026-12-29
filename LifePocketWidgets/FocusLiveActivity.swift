//
//  FocusLiveActivity.swift
//  LifePocketWidgets
//

import ActivityKit
import SwiftUI
import WidgetKit

@main
struct LifePocketWidgets: WidgetBundle {
    var body: some Widget {
        FocusLiveActivity()
    }
}

private typealias Context = ActivityViewContext<FocusActivityAttributes>

struct FocusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            FocusBanner(context: context)
                .padding(16)
                .activityBackgroundTint(Color(red: 0.08, green: 0.10, blue: 0.11))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(FocusActivityAttributes.deepLink(for: context.state.phase))
        } dynamicIsland: { context in
            let style = PhaseStyle(context.state.phase)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(style.title, systemImage: style.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(style.color)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(statusText(context))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        CountdownText(context: context)
                            .font(.system(size: 40, weight: .medium, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                        FocusProgress(context: context, color: style.color)
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: context.isStale ? "checkmark.circle.fill" : (context.state.isPaused ? "pause.fill" : style.symbol))
                    .foregroundStyle(style.color)
            } compactTrailing: {
                CountdownText(context: context)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(style.color)
                    .frame(width: context.state.endDate.timeIntervalSince(context.state.startDate) >= 3600 ? 60 : 46)
            } minimal: {
                Image(systemName: context.isStale ? "checkmark" : style.symbol)
                    .foregroundStyle(style.color)
            }
            .keylineTint(style.color)
            .widgetURL(FocusActivityAttributes.deepLink(for: context.state.phase))
        }
    }
}

private func statusText(_ context: Context) -> String {
    if context.isStale { return "Finished" }
    if context.state.isPaused { return "Paused" }
    return "Ends \(context.state.endDate.formatted(date: .omitted, time: .shortened))"
}

private struct PhaseStyle {
    let title: String
    let symbol: String
    let color: Color

    init(_ phase: String) {
        switch phase {
        case "meditation":
            (title, symbol, color) = ("Meditation", "figure.mind.and.body", Color(red: 0.98, green: 0.52, blue: 0.42))
        case "shortBreak":
            (title, symbol, color) = ("Short break", "cup.and.saucer.fill", Color(red: 0.32, green: 0.71, blue: 0.49))
        case "longBreak":
            (title, symbol, color) = ("Long break", "leaf.fill", Color(red: 0.98, green: 0.52, blue: 0.42))
        default:
            (title, symbol, color) = ("Deep work", "brain.head.profile", Color(red: 0.18, green: 0.83, blue: 0.75))
        }
    }
}

private struct CountdownText: View {
    let context: Context

    var body: some View {
        Group {
            if context.isStale {
                Text("Done")
            } else if let left = context.state.pausedRemaining {
                Text(left >= 3600
                    ? String(format: "%d:%02d:%02d", left / 3600, (left % 3600) / 60, left % 60)
                    : String(format: "%d:%02d", left / 60, left % 60))
            } else {
                Text(timerInterval: context.state.interval, countsDown: true)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

private struct FocusProgress: View {
    let context: Context
    let color: Color

    var body: some View {
        Group {
            if context.isStale {
                ProgressView(value: 0)
            } else if let left = context.state.pausedRemaining {
                let total = max(1, context.state.endDate.timeIntervalSince(context.state.startDate))
                ProgressView(value: min(1, Double(left) / total))
            } else {
                ProgressView(timerInterval: context.state.interval, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            }
        }
        .progressViewStyle(.linear)
        .tint(color)
    }
}

private struct FocusBanner: View {
    let context: Context

    var body: some View {
        let style = PhaseStyle(context.state.phase)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: context.isStale ? "checkmark" : style.symbol)
                    .font(.title3)
                    .foregroundStyle(style.color)
                    .frame(width: 44, height: 44)
                    .background(style.color.opacity(0.18), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(statusText(context))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.65))
                }
                .layoutPriority(1)
                Spacer(minLength: 0)
                CountdownText(context: context)
                    .font(.system(size: 34, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.white)
                    .frame(maxWidth: 140, alignment: .trailing)
            }
            FocusProgress(context: context, color: style.color)
        }
    }
}
