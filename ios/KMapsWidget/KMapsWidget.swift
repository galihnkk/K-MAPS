import WidgetKit
import SwiftUI
import ActivityKit

@main
struct KMapsWidgetBundle: WidgetBundle {
    var body: some Widget {
        NavLiveActivityWidget()
    }
}

/// Live Activity navigasi: Dynamic Island (ringkas, minimal, diperluas) + Lock Screen.
struct NavLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NavActivityAttributes.self) { context in
            LockScreenNavView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.88))
                .activitySystemActionForegroundColor(Color.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: ManeuverStyle.symbol(for: context.state.maneuver))
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(context.state.offRoute ? Color.orange : Color.cyan)
                        .frame(width: 44, height: 44)
                        .background(Color.cyan.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.offRoute ? "Keluar Jalur" : context.state.distanceText)
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(context.state.offRoute ? Color.orange : Color.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        if context.state.speedLimit > 0 {
                            Text("Batas \(context.state.speedLimit) km/j")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(context.state.overspeed ? Color.red : Color.white.opacity(0.7))
                        }
                    }
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.state.instruction)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        HStack(spacing: 8) {
                            if !context.state.streetName.isEmpty {
                                Text(context.state.streetName)
                                    .font(.caption)
                                    .foregroundStyle(Color.white.opacity(0.7))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            Text(context.state.etaText)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.white.opacity(0.85))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: ManeuverStyle.symbol(for: context.state.maneuver))
                    .foregroundStyle(context.state.offRoute ? Color.orange : Color.cyan)
            } compactTrailing: {
                Text(context.state.offRoute ? "!" : context.state.distanceText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(context.state.offRoute ? Color.orange : Color.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } minimal: {
                Image(systemName: ManeuverStyle.symbol(for: context.state.maneuver))
                    .foregroundStyle(context.state.offRoute ? Color.orange : Color.cyan)
            }
            .keylineTint(Color.cyan)
        }
    }
}

/// Tampilan Lock Screen / banner Live Activity.
struct LockScreenNavView: View {
    let context: ActivityViewContext<NavActivityAttributes>

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: ManeuverStyle.symbol(for: context.state.maneuver))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(context.state.offRoute ? Color.orange : Color.cyan)
                    .frame(width: 54, height: 54)
                    .background(Color.cyan.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.offRoute ? "Keluar Jalur" : context.state.distanceText)
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(context.state.offRoute ? Color.orange : Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(context.state.instruction)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if !context.state.streetName.isEmpty {
                        Text(context.state.streetName)
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                if context.state.speedLimit > 0 {
                    VStack(spacing: 2) {
                        ZStack {
                            Circle()
                                .fill(context.state.overspeed ? Color.red : Color.white)
                                .frame(width: 40, height: 40)
                            Circle()
                                .stroke(context.state.overspeed ? Color.white : Color.red, lineWidth: 3.5)
                                .frame(width: 40, height: 40)
                            Text("\(context.state.speedLimit)")
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                .foregroundStyle(context.state.overspeed ? Color.white : Color.black)
                        }
                        if context.state.overspeed {
                            Text("TERLALU CEPAT")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(Color.red)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                Label(context.attributes.destination, systemImage: "mappin.circle.fill")
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(context.state.remainingText)
                Text("•")
                Text(context.state.etaText).lineLimit(1)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.white.opacity(0.85))
        }
        .padding(14)
    }
}
