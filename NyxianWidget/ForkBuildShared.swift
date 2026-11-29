/*
 Fork doctoralvarez/Nyxian — version 1.1.1
 Changelog:
  - 1.1.1 (2026-11-29): a build with a result (failed, cancelled, ok) counts as
    ended, so its timer stops even without an end time.
  - 1.1.0 (2026-11-29): several builds at once (up to 3 .ipa exported from
    the projects list): every build has an id, the state lists the others
    of the same batch (running, or just ended), and the Live Activity's
    state carries the build it shows first and the others, as rows.
  - 1.0.0 (2026-11-28): what Nyxian shares with its build widget and its
    build Live Activity (Dynamic Island): the state of the build in progress
    (project, Run / Export .ipa / Build, stage, progress, start, result) and
    the last builds, kept in the App Group; the Live Activity's attributes.
    The same file is in Nyxian/UI and NyxianWidget (keep them identical).
*/

import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/// One build as the widget and the Live Activity show it
struct ForkBuildSnapshot: Codable, Hashable {
    var id: String? = nil               // 1.1: which build (several can run at once)
    var project: String = ""
    var kind: String = "run"            // run | export | build
    var stage: String = "prepare"       // prepare | compile | extensions | install | package | done
    var progress: Double = 0            // 0...1 of the whole build
    var started: Date = Date()
    var finished: Date? = nil
    var result: String? = nil           // ok | failed | cancelled (nil while it builds)

    /* 1.1.1: a build with a result has ended, even if its end time was not saved: its clock stops */
    var running: Bool { finished == nil && result == nil }
    var percent: Int { Int((min(max(progress, 0), 1) * 100).rounded(.down)) }
    var seconds: Int { Int((finished ?? Date()).timeIntervalSince(started).rounded()) }
}

struct ForkBuildState: Codable, Equatable {
    var current: ForkBuildSnapshot? = nil
    var history: [ForkBuildSnapshot] = []     // last builds, newest first (up to 5)
    var others: [ForkBuildSnapshot]? = nil    // 1.1: the other builds running with `current` (or just ended)
}

enum ForkBuildShared {
    static let baseGroup: String = "group.org.emexlabs.nyxian.shared"
    static let widgetKind: String = "NyxianBuildWidget"
    static let stateKey: String = "fork.build.state"
    static let liveActivityKey: String = "fork.build.liveActivity"

    /// The App Group really given to this copy (SideStore adds the Team ID to it)
    static let group: String? = {
        let fm = FileManager.default
        var candidates: [String] = []
        if let alt = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidates.append(contentsOf: alt.filter { $0.hasPrefix(baseGroup) })
        }
        let parts: [String] = (Bundle.main.bundleIdentifier ?? "").components(separatedBy: ".")
        for p in parts where p.count == 10 && p.allSatisfy({ $0.isUppercase || $0.isNumber }) {
            candidates.append(baseGroup + "." + p)
        }
        candidates.append(baseGroup)
        for c in candidates where fm.containerURL(forSecurityApplicationGroupIdentifier: c) != nil { return c }
        return nil
    }()

    private static var defaults: UserDefaults? {
        guard let g = group else { return nil }
        return UserDefaults(suiteName: g)
    }

    static func load() -> ForkBuildState {
        guard let d = defaults?.data(forKey: stateKey),
              let s = try? JSONDecoder().decode(ForkBuildState.self, from: d) else { return ForkBuildState() }
        return s
    }

    static func save(_ s: ForkBuildState) {
        guard let d = try? JSONEncoder().encode(s) else { return }
        defaults?.set(d, forKey: stateKey)
    }

    // MARK: texts and symbols

    static func kindTitle(_ kind: String) -> String {
        switch kind {
        case "export": return "Export .ipa"
        case "build": return "Build"
        default: return "Run"
        }
    }

    static func stageTitle(_ s: ForkBuildSnapshot) -> String {
        if let r = s.result {
            switch r {
            case "ok": return s.kind == "export" ? ".ipa ready" : (s.kind == "build" ? "Built" : "Installed")
            case "cancelled": return "Cancelled"
            default: return "Failed"
            }
        }
        switch s.stage {
        case "prepare": return "Preparing"
        case "compile": return "Compiling"
        case "extensions": return "Building widgets"
        case "install": return s.kind == "export" ? "Signing" : "Installing"
        case "package": return "Creating .ipa"
        default: return "Finishing"
        }
    }

    static func stageSymbol(_ s: ForkBuildSnapshot) -> String {
        if let r = s.result {
            switch r {
            case "ok": return "checkmark.circle.fill"
            case "cancelled": return "xmark.circle.fill"
            default: return "exclamationmark.triangle.fill"
            }
        }
        switch s.stage {
        case "prepare": return "gearshape.2.fill"
        case "compile": return "hammer.fill"
        case "extensions": return "square.stack.3d.up.fill"
        case "install": return s.kind == "export" ? "signature" : "arrow.down.app.fill"
        case "package": return "shippingbox.fill"
        default: return "hammer.fill"
        }
    }

    static func duration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds) s" }
        return "\(seconds / 60) min \(seconds % 60) s"
    }
}

#if canImport(ActivityKit)
/// The build Live Activity (lock screen and Dynamic Island)
struct ForkBuildActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var stage: String
        var progress: Double
        var finished: Date?
        var result: String?
        /* 1.1: with several builds, the one shown first (it can change as they end) and the others */
        var main: ForkBuildSnapshot? = nil
        var others: [ForkBuildSnapshot]? = nil
    }
    var project: String
    var kind: String
    var started: Date

    func snapshot(_ c: ContentState) -> ForkBuildSnapshot {
        if let m = c.main { return m }
        return ForkBuildSnapshot(project: project, kind: kind, stage: c.stage, progress: c.progress,
                                 started: started, finished: c.finished, result: c.result)
    }

    /// 1.1: the other builds, as rows under the first one
    func others(_ c: ContentState) -> [ForkBuildSnapshot] { c.others ?? [] }
}
#endif
