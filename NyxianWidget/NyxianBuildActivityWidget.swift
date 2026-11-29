/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-11-29): several builds at once (up to 3 .ipa exports): the lock
    screen shows the first one and a line for each other; the Dynamic Island
    "42% +2" (compact) and the others under the bar (expanded).
  - 1.0.0 (2026-11-28): the build Live Activity: on the lock screen project,
    Run / Export .ipa / Build, stage, time and a bar; in the Dynamic Island
    the hammer and the percentage (compact), the ring (minimal) and all of it
    when expanded. At the end it shows how it went for 2 minutes.
*/

import ActivityKit
import WidgetKit
import SwiftUI

struct NyxianBuildActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ForkBuildActivityAttributes.self) { context in
            NyxianBuildLockView(snapshot: context.attributes.snapshot(context.state),
                                others: context.attributes.others(context.state))
                .padding(14)
                .activityBackgroundTint(Color.black.opacity(0.65))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "nyxian://"))
        } dynamicIsland: { context in
            let s: ForkBuildSnapshot = context.attributes.snapshot(context.state)
            let others: [ForkBuildSnapshot] = context.attributes.others(context.state)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    NyxianBuildRing(snapshot: s, lineWidth: 5).frame(width: 44, height: 44).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(ForkBuildShared.kindTitle(s.kind))
                        .font(.caption.weight(.semibold))
                        .foregroundColor(NyxianBuildStyle.color(s))
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(s.project).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        NyxianBuildStageLine(snapshot: s).font(.caption).foregroundColor(.secondary)
                        NyxianBuildBar(snapshot: s)
                        ForEach(others, id: \.self) { NyxianBuildMiniRow(snapshot: $0) }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: ForkBuildShared.stageSymbol(s))
                    .foregroundColor(NyxianBuildStyle.color(s))
            } compactTrailing: {
                if s.running {
                    /* 1.1: "42% +2" with other builds */
                    Text("\(s.percent)%" + (others.isEmpty ? "" : " +\(others.count)"))
                        .font(.caption.weight(.bold)).monospacedDigit()
                } else {
                    Text(ForkBuildShared.stageTitle(s)).font(.caption2.weight(.semibold)).lineLimit(1)
                }
            } minimal: {
                NyxianBuildRing(snapshot: s, lineWidth: 3, showPercent: false)
            }
            .widgetURL(URL(string: "nyxian://"))
        }
    }
}

struct NyxianBuildLockView: View {
    let snapshot: ForkBuildSnapshot
    var others: [ForkBuildSnapshot] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            main
            /* 1.1: the other .ipa exported at the same time */
            ForEach(others, id: \.self) { NyxianBuildMiniRow(snapshot: $0, light: true) }
        }
    }

    private var main: some View {
        HStack(spacing: 12) {
            NyxianBuildRing(snapshot: snapshot, lineWidth: 6).frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(snapshot.project).font(.headline).foregroundColor(.white).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(ForkBuildShared.kindTitle(snapshot.kind))
                        .font(.caption.weight(.semibold))
                        .foregroundColor(NyxianBuildStyle.color(snapshot))
                }
                NyxianBuildStageLine(snapshot: snapshot).font(.caption).foregroundColor(.white.opacity(0.75))
                NyxianBuildBar(snapshot: snapshot)
            }
        }
    }
}
