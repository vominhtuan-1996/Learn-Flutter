import ActivityKit
import SwiftUI
import WidgetKit

// MARK: - Style helpers

extension Color {
    /// ARGB int from Flutter `Color.toARGB32()`.
    init(argb: Int) {
        self.init(
            .sRGB,
            red: Double((argb >> 16) & 0xFF) / 255,
            green: Double((argb >> 8) & 0xFF) / 255,
            blue: Double(argb & 0xFF) / 255,
            opacity: Double((argb >> 24) & 0xFF) / 255
        )
    }
}

extension LiveActivityAttributes {
    var accent: Color { Color(argb: accentColor) }
    var background: Color { Color(argb: backgroundColor) }
    var text: Color { Color(argb: textColor) }
}

// MARK: - Lock Screen View

struct LiveActivityLockScreenView: View {
    let attributes: LiveActivityAttributes
    let state: LiveActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: attributes.icon)
                    .foregroundStyle(attributes.accent)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(attributes.title)
                        .font(.headline)
                        .foregroundStyle(attributes.text)
                    Text(attributes.subtitle)
                        .font(.caption)
                        .foregroundStyle(attributes.text.opacity(0.7))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.eta)
                        .font(.headline)
                        .foregroundStyle(attributes.accent)
                    Text(attributes.etaLabel)
                        .font(.caption2)
                        .foregroundStyle(attributes.text.opacity(0.7))
                }
            }

            ProgressView(value: state.progress)
                .tint(attributes.accent)
                .scaleEffect(x: 1, y: 1.5)

            Text(state.status)
                .font(.caption)
                .foregroundStyle(attributes.text.opacity(0.7))
        }
        .padding()
    }
}

// MARK: - Widget Configuration

struct LiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LiveActivityAttributes.self) { context in
            // Lock Screen / Notification banner
            LiveActivityLockScreenView(
                attributes: context.attributes,
                state: context.state
            )
            .activityBackgroundTint(context.attributes.background)
            .activitySystemActionForegroundColor(context.attributes.text)

        } dynamicIsland: { context in
            // Dynamic Island background is always black — text stays white, accent for highlights.
            let attrs = context.attributes
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: attrs.icon)
                        .foregroundStyle(attrs.accent)
                        .font(.title2)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.eta)
                        .font(.headline)
                        .foregroundStyle(attrs.accent)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(attrs.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ProgressView(value: context.state.progress)
                            .tint(attrs.accent)
                        Text(context.state.status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                }
            } compactLeading: {
                Image(systemName: attrs.icon)
                    .foregroundStyle(attrs.accent)
            } compactTrailing: {
                Text(context.state.eta)
                    .font(.caption2)
                    .bold()
                    .foregroundStyle(attrs.accent)
            } minimal: {
                Image(systemName: attrs.icon)
                    .foregroundStyle(attrs.accent)
            }
            .keylineTint(attrs.accent)
        }
    }
}
