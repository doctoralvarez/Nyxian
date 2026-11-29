/*
 Fork doctoralvarez/Nyxian — version 1.1.1
 Changelog:
  - 1.1.1 (2026-11-29): after a build ends (failed, cancelled or done) no clock keeps
    running: the small widget shows the time it ended ("Ended 3:21")
    instead of a counter that kept going up.
  - 1.1.0 (2026-11-29): several builds at once (up to 3 .ipa exports): the medium
    widget lists the others under the bar, small and rectangular "+2".
  - 1.0.0 (2026-11-28): "Nyxian Build" widget. While a Run, Export (.ipa) or
    Build goes on: project, stage, percentage, time and a bar; afterwards how
    the last builds went (result, time it took, how long ago). Home screen
    small and medium; lock screen circular, rectangular and inline. Tapping
    it opens Nyxian.
*/

import WidgetKit
import SwiftUI

struct NyxianBuildEntry: TimelineEntry {
    let date: Date
    let state: ForkBuildState
}

struct NyxianBuildProvider: TimelineProvider {
    func placeholder(in context: Context) -> NyxianBuildEntry {
        NyxianBuildEntry(date: Date(), state: NyxianBuildProvider.example)
    }

    func getSnapshot(in context: Context, completion: @escaping (NyxianBuildEntry) -> Void) {
        let s: ForkBuildState = context.isPreview ? NyxianBuildProvider.example : ForkBuildShared.load()
        completion(NyxianBuildEntry(date: Date(), state: s))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NyxianBuildEntry>) -> Void) {
        let s = ForkBuildShared.load()
        let entry = NyxianBuildEntry(date: Date(), state: s)
        // while it builds Nyxian reloads the widget; a build that never ended is shown as such after a while
        let next: Date = Date().addingTimeInterval(s.current != nil ? 60 : 30 * 60)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    static let example: ForkBuildState = {
        var s = ForkBuildState()
        s.current = ForkBuildSnapshot(project: "MiAnalisis", kind: "export", stage: "compile", progress: 0.42,
                                      started: Date().addingTimeInterval(-37), finished: nil, result: nil)
        return s
    }()
}

struct NyxianBuildWidget: Widget {
    static let families: [WidgetFamily] = [WidgetFamily.systemSmall, WidgetFamily.systemMedium,
                                           WidgetFamily.accessoryCircular, WidgetFamily.accessoryRectangular,
                                           WidgetFamily.accessoryInline]

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ForkBuildShared.widgetKind, provider: NyxianBuildProvider()) { entry in
            NyxianBuildWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "nyxian://"))
        }
        .configurationDisplayName("Nyxian Build")
        .description("Progress of the build, run or .ipa export, and how the last builds went.")
        .supportedFamilies(NyxianBuildWidget.families)
    }
}

struct NyxianBuildWidgetView: View {
    let entry: NyxianBuildEntry
    @Environment(\.widgetFamily) private var family

    /// The build to show: the one in progress, else the last one
    private var shown: ForkBuildSnapshot? {
        if let c = entry.state.current {
            // more than 30 min without ending: Nyxian was closed during the build
            if Date().timeIntervalSince(c.started) > 30 * 60 {
                var x = c
                x.finished = c.started
                x.result = "cancelled"
                return x
            }
            return c
        }
        return entry.state.history.first
    }

    /// 1.1: the other builds running with it (several .ipa exported at once)
    private var others: [ForkBuildSnapshot] {
        guard let c = entry.state.current, Date().timeIntervalSince(c.started) <= 30 * 60 else { return [] }
        return entry.state.others ?? []
    }

    var body: some View {
        if let s = shown {
            switch family {
            case .systemMedium: medium(s)
            case .accessoryCircular: NyxianBuildRing(snapshot: s, lineWidth: 4).padding(2)
            case .accessoryRectangular: rectangular(s)
            case .accessoryInline: inline(s)
            default: small(s)
            }
        } else {
            empty
        }
    }

    // MARK: families

    private func small(_ s: ForkBuildSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                NyxianBuildRing(snapshot: s, lineWidth: 5).frame(width: 46, height: 46)
                Spacer(minLength: 0)
                Text(ForkBuildShared.kindTitle(s.kind))
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(NyxianBuildStyle.color(s))
            }
            Spacer(minLength: 0)
            Text(s.project).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
            NyxianBuildStageLine(snapshot: s).font(.caption2).foregroundColor(.secondary)
            if s.running && !others.isEmpty {
                Text("+\(others.count) more").font(.caption2.weight(.semibold)).foregroundColor(.purple)
            }
            if !s.running, let f = s.finished {
                /* 1.1.1: the time it ended, fixed (".relative" kept counting up after a failed build) */
                (Text("Ended ") + Text(f, style: .time)).font(.caption2).foregroundColor(.secondary).lineLimit(1)
            }
        }
    }

    private func medium(_ s: ForkBuildSnapshot) -> some View {
        HStack(spacing: 14) {
            NyxianBuildRing(snapshot: s, lineWidth: 7).frame(width: 74, height: 74)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(s.project).font(.headline).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(ForkBuildShared.kindTitle(s.kind))
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(NyxianBuildStyle.color(s).opacity(0.18)))
                        .foregroundColor(NyxianBuildStyle.color(s))
                }
                NyxianBuildStageLine(snapshot: s).font(.caption).foregroundColor(.secondary)
                if s.running {
                    NyxianBuildBar(snapshot: s)
                    /* 1.1: the other .ipa exported at the same time */
                    ForEach(others, id: \.self) { NyxianBuildMiniRow(snapshot: $0) }
                } else {
                    historyRows
                }
            }
        }
    }

    private var historyRows: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(entry.state.history.dropFirst().prefix(2).enumerated()), id: \.offset) { item in
                HStack(spacing: 4) {
                    Image(systemName: ForkBuildShared.stageSymbol(item.element))
                        .foregroundColor(NyxianBuildStyle.color(item.element))
                    Text(item.element.project).lineLimit(1)
                    Spacer(minLength: 2)
                    Text(ForkBuildShared.duration(item.element.seconds)).monospacedDigit()
                }
                .font(.caption2)
                .foregroundColor(.secondary)
            }
        }
    }

    private func rectangular(_ s: ForkBuildSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "hammer.fill")
                Text(s.project).font(.headline).lineLimit(1)
                if s.running && !others.isEmpty { Text("+\(others.count)").font(.caption.weight(.bold)) }
            }
            NyxianBuildStageLine(snapshot: s).font(.caption)
            NyxianBuildBar(snapshot: s, height: 4)
        }
    }

    private func inline(_ s: ForkBuildSnapshot) -> some View {
        let t: String = s.running ? "\(s.project) \u{B7} \(s.percent)%" : "\(s.project) \u{B7} \(ForkBuildShared.stageTitle(s))"
        return Label(t, systemImage: ForkBuildShared.stageSymbol(s))
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "hammer.fill").font(.title2).foregroundColor(.blue)
            Text("No builds yet").font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
