/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-11-28): the progress of a Run, Export (.ipa) or Build on the
    lock screen and in the Dynamic Island (Live Activity) and in the Nyxian
    Build widget: project, stage (preparing, compiling, building widgets,
    signing / installing, creating the .ipa), percentage and time; at the end
    how it went, for 2 minutes. Settings › Toolchain › "Build Live Activity"
    turns the Live Activity off (the widget always follows the build).
*/

import Foundation
import UIKit
import ActivityKit
import WidgetKit

enum ForkBuildLive {
    private static var snapshot: ForkBuildSnapshot? = nil
    private static var activity: Activity<ForkBuildActivityAttributes>? = nil
    private static var lastPushed: Date = .distantPast
    private static var lastPercent: Int = -1
    private static var lastStage: String = ""
    private static var lastWidgetReload: Date = .distantPast

    static var liveActivityOn: Bool {
        UserDefaults.standard.object(forKey: ForkBuildShared.liveActivityKey) as? Bool ?? true
    }

    private static func kindName(_ t: NXBuilder.BuildType) -> String {
        switch t {
        case .export: return "export"
        case .build: return "build"
        default: return "run"
        }
    }

    // MARK: start, stage, progress, end (main thread)

    static func begin(project: String, buildType: NXBuilder.BuildType) {
        onMain {
            let s = ForkBuildSnapshot(project: project, kind: kindName(buildType), stage: "prepare",
                                      progress: 0.01, started: Date(), finished: nil, result: nil)
            snapshot = s
            lastPercent = -1
            lastStage = ""
            saveCurrent(s)
            reloadWidget(force: true)
            startActivity(s)
        }
    }

    /// prepare | compile | extensions | install | package (from any thread)
    static func stage(_ name: String) {
        onMain {
            guard var s = snapshot, s.running else { return }
            s.stage = name
            s.progress = max(s.progress, base(of: name))
            snapshot = s
            push(force: true)
        }
    }

    /// Every half second while it builds (ForkBackgroundBuild's timer)
    static func tick() {
        guard var s = snapshot, s.running else { return }
        let circle: Double = min(max(XCButton.forkProgress(), 0), 1)
        let p: Double = (s.stage == "compile") ? (0.05 + 0.80 * circle) : base(of: s.stage)
        if p > s.progress { s.progress = p }
        snapshot = s
        push(force: false)
    }

    static func finish(result: Bool, cancelled: Bool) {
        onMain {
            guard var s = snapshot else { return }
            s.finished = Date()
            s.result = cancelled ? "cancelled" : (result ? "ok" : "failed")
            s.stage = "done"
            if result && !cancelled { s.progress = 1 }
            snapshot = nil
            var state = ForkBuildShared.load()
            state.current = nil
            state.history.insert(s, at: 0)
            if state.history.count > 5 { state.history.removeLast(state.history.count - 5) }
            ForkBuildShared.save(state)
            reloadWidget(force: true)
            endActivity(s)
        }
    }

    // MARK: inside

    /// Share of the whole build where each stage starts
    private static func base(of stage: String) -> Double {
        switch stage {
        case "prepare": return 0.02
        case "compile": return 0.05
        case "extensions": return 0.86
        case "install": return 0.90
        case "package": return 0.95
        default: return 1
        }
    }

    private static func onMain(_ f: @escaping () -> Void) {
        if Thread.isMainThread { f() } else { DispatchQueue.main.async(execute: f) }
    }

    private static func saveCurrent(_ s: ForkBuildSnapshot) {
        var state = ForkBuildShared.load()
        state.current = s
        ForkBuildShared.save(state)
    }

    private static func push(force: Bool) {
        guard let s = snapshot else { return }
        let changedStage: Bool = s.stage != lastStage
        let changedPercent: Bool = s.percent != lastPercent
        if !force && !changedStage && !changedPercent { return }
        // the system limits updates: at most one a second unless the stage changed
        if !force && !changedStage && Date().timeIntervalSince(lastPushed) < 1.0 { return }
        lastPushed = Date()
        lastPercent = s.percent
        lastStage = s.stage
        saveCurrent(s)
        reloadWidget(force: changedStage)
        updateActivity(s)
    }

    /// Widgets: on every stage, otherwise every 5 s (iOS limits widget reloads)
    private static func reloadWidget(force: Bool) {
        if !force && Date().timeIntervalSince(lastWidgetReload) < 5 { return }
        lastWidgetReload = Date()
        WidgetCenter.shared.reloadTimelines(ofKind: ForkBuildShared.widgetKind)
    }

    private static func state(_ s: ForkBuildSnapshot) -> ForkBuildActivityAttributes.ContentState {
        return ForkBuildActivityAttributes.ContentState(stage: s.stage, progress: s.progress, finished: s.finished, result: s.result)
    }

    private static func startActivity(_ s: ForkBuildSnapshot) {
        // a Live Activity left by a build that never ended (Nyxian closed)
        for old in Activity<ForkBuildActivityAttributes>.activities {
            Task { await old.end(nil, dismissalPolicy: .immediate) }
        }
        activity = nil
        guard liveActivityOn, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = ForkBuildActivityAttributes(project: s.project, kind: s.kind, started: s.started)
        let content = ActivityContent(state: state(s), staleDate: Date().addingTimeInterval(15 * 60))
        do {
            activity = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            NSLog("[fork] build Live Activity: %@", "\(error)")
        }
    }

    private static func updateActivity(_ s: ForkBuildSnapshot) {
        guard let a = activity else { return }
        let content = ActivityContent(state: state(s), staleDate: Date().addingTimeInterval(15 * 60))
        Task { await a.update(content) }
    }

    private static func endActivity(_ s: ForkBuildSnapshot) {
        guard let a = activity else { return }
        activity = nil
        let content = ActivityContent(state: state(s), staleDate: nil)
        // how it went stays visible for 2 minutes
        Task { await a.end(content, dismissalPolicy: .after(Date().addingTimeInterval(120))) }
    }
}
