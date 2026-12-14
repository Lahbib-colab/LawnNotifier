import SwiftUI
import WidgetKit
import ActivityKit

@main
struct LawnWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LawnLiveActivity()
    }
}

private let leafGreen = Color(red: 0.19, green: 0.82, blue: 0.35)

struct LawnLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LawnActivityAttributes.self) { context in
            // Écran verrouillé / bannière
            HStack(spacing: 14) {
                Image(systemName: "leaf.fill")
                    .font(.title2)
                    .foregroundStyle(leafGreen)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tonte en cours").font(.headline)
                    Text(context.attributes.city).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(context.state.startDate, style: .timer)
                        .font(.title2.monospacedDigit().weight(.semibold))
                        .multilineTextAlignment(.trailing)
                    HStack(spacing: 4) {
                        Image(systemName: context.state.symbol)
                        Text("\(context.state.temp)°")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color.black.opacity(0.6))
            .activitySystemActionForegroundColor(leafGreen)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "leaf.fill").font(.title2).foregroundStyle(leafGreen)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.startDate, style: .timer)
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 90)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("Tonte en cours").font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Label(context.attributes.city, systemImage: "mappin.and.ellipse")
                        Spacer()
                        Label("\(context.state.temp)°", systemImage: context.state.symbol)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "leaf.fill").foregroundStyle(leafGreen)
            } compactTrailing: {
                Text(context.state.startDate, style: .timer)
                    .monospacedDigit()
                    .frame(width: 48)
                    .foregroundStyle(leafGreen)
            } minimal: {
                Image(systemName: "leaf.fill").foregroundStyle(leafGreen)
            }
            .keylineTint(leafGreen)
        }
    }
}
