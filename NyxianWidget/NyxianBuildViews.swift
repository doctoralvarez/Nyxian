/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-11-29): NyxianBuildMiniRow: the other builds of a batch (several
    .ipa exported at once), one line each under the first.
  - 1.0.0 (2026-11-28): the pieces both the widget and the Live Activity
    draw: the progress ring, the bar, the stage line and the colors.
*/

import SwiftUI

enum NyxianBuildStyle {
    static func color(_ s: ForkBuildSnapshot) -> Color {
        switch s.result {
        case "ok": return .green
        case "failed": return .red
        case "cancelled": return .gray
        default: return s.kind == "export" ? .purple : .blue
        }
    }
}

struct NyxianBuildRing: View {
    let snapshot: ForkBuildSnapshot
    var lineWidth: CGFloat = 5
    var showPercent: Bool = true

    var body: some View {
        let color: Color = NyxianBuildStyle.color(snapshot)
        let fraction: Double = snapshot.running ? snapshot.progress : 1
        ZStack {
            Circle().stroke(color.opacity(0.25), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(fraction))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if snapshot.running && showPercent {
                Text("\(snapshot.percent)%")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
            } else {
                Image(systemName: ForkBuildShared.stageSymbol(snapshot))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(color)
            }
        }
    }
}

struct NyxianBuildBar: View {
    let snapshot: ForkBuildSnapshot
    var height: CGFloat = 6

    var body: some View {
        let color: Color = NyxianBuildStyle.color(snapshot)
        let fraction: Double = snapshot.running ? snapshot.progress : 1
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.22))
                Capsule().fill(color).frame(width: max(height, g.size.width * CGFloat(fraction)))
            }
        }
        .frame(height: height)
    }
}

/// 1.1: one more build of the batch, under the first: symbol, project, percentage or result, thin bar
struct NyxianBuildMiniRow: View {
    let snapshot: ForkBuildSnapshot
    var light: Bool = false        // on the dark Live Activity background

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Image(systemName: ForkBuildShared.stageSymbol(snapshot))
                    .foregroundColor(NyxianBuildStyle.color(snapshot))
                Text(snapshot.project).lineLimit(1)
                    .foregroundColor(light ? .white : .primary)
                Spacer(minLength: 4)
                Text(snapshot.running ? "\(snapshot.percent)%" : ForkBuildShared.stageTitle(snapshot))
                    .monospacedDigit()
                    .foregroundColor(light ? .white.opacity(0.75) : .secondary)
            }
            .font(.caption.weight(.medium))
            if snapshot.running { NyxianBuildBar(snapshot: snapshot, height: 3) }
        }
    }
}

/// "Compiling · 42%" / "Installed · 38 s"
struct NyxianBuildStageLine: View {
    let snapshot: ForkBuildSnapshot

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: ForkBuildShared.stageSymbol(snapshot))
                .foregroundColor(NyxianBuildStyle.color(snapshot))
            Text(ForkBuildShared.stageTitle(snapshot))
            if snapshot.running {
                Text("\u{B7}")
                Text(snapshot.started, style: .timer).monospacedDigit()
            } else {
                Text("\u{B7} " + ForkBuildShared.duration(snapshot.seconds))
            }
        }
        .lineLimit(1)
    }
}
