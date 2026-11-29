/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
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
