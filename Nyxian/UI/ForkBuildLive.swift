/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-11-29): several builds at once (up to 3 .ipa exported from
    the projects list, ForkParallelExport): each one has an id, its own
    progress and stage; one Live Activity shows them as rows (the first
    running one on top) and the widget lists them. The batch ends when the
    last one does; then every result stays for 2 minutes.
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
    /// The builds shown now, in the order they started: those running and those of the
    /// same batch that ended meanwhile (main thread)
    private static var batch: [ForkBuildSnapshot] = []
    /// How far each running build's compile is (0…1)
    private static var progressOf: [String: () -> Double] = [:]
    private static var activity: Activity<ForkBuildActivityAttributes>? = nil
    private static var lastPushed: Date = .distantPast
    private static var lastSignature: String = ""
    private static var lastWidgetReload: Date = .distantPast

    /// The build started from a project's window (Run, Export, Build, preview), for the stages
    static var editorID: String? = nil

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

    // MARK: start, stage, progress, end

    /// A build starts (main thread); `progress` is read every half second. Returns its id.
    @discardableResult
    static func begin(project: String, buildType: NXBuilder.BuildType,
                      progress: @escaping () -> Double = { XCButton.forkProgress() }) -> String {
        let id = UUID().uuidString
        let start = {
            /* nothing running: a new batch (the results of the last one go) */
            if !batch.contains(where: { $0.running }) { batch = [] }
            var s = ForkBuildSnapshot(project: project, kind: kindName(buildType), stage: "prepare",
                                      progress: 0.01, started: Date(), finished: nil, result: nil)
            s.id = id
            batch.append(s)
            progressOf[id] = progress
            lastSignature = ""
            saveState()
            reloadWidget(force: true)
            if activity == nil { startActivity() } else { updateActivity() }
        }
        if Thread.isMainThread { start() } else { DispatchQueue.main.sync(execute: start) }
        return id
    }

    /// prepare | compile | extensions | install | package (from any thread)
    static func stage(_ name: String, id: String?) {
        guard let id else { return }
        onMain {
            guard let i = batch.firstIndex(where: { $0.id == id }), batch[i].running else { return }
            batch[i].stage = name
            batch[i].progress = max(batch[i].progress, base(of: name))
            push(force: true)
        }
    }

    /// Every half second while something builds (ForkBackgroundBuild's timer)
    static func tick() {
        var changed = false
        for i in batch.indices where batch[i].running {
            guard let id = batch[i].id else { continue }
            let circle: Double = min(max(progressOf[id]?() ?? 0, 0), 1)
            let p: Double = (batch[i].stage == "compile") ? (0.05 + 0.80 * circle) : base(of: batch[i].stage)
            if p > batch[i].progress { batch[i].progress = p; changed = true }
        }
        if changed { push(force: false) }
    }

    static func finish(id: String?, result: Bool, cancelled: Bool) {
        guard let id else { return }
        onMain {
            guard let i = batch.firstIndex(where: { $0.id == id }), batch[i].running else { return }
            batch[i].finished = Date()
            batch[i].result = cancelled ? "cancelled" : (result ? "ok" : "failed")
            batch[i].stage = "done"
            if result && !cancelled { batch[i].progress = 1 }
            progressOf[id] = nil
            var state = ForkBuildShared.load()
            state.history.insert(batch[i], at: 0)
            if state.history.count > 5 { state.history.removeLast(state.history.count - 5) }
            ForkBuildShared.save(state)
            if batch.contains(where: { $0.running }) {
                push(force: true)
            } else {
                saveState()
                reloadWidget(force: true)
                endActivity()
            }
        }
    }

    /// 0…1 of the builds running now (the background task's banner)
    static var overallProgress: Double {
        let running = batch.filter { $0.running }
        guard !running.isEmpty else { return 1 }
        return running.reduce(0) { $0 + $1.progress } / Double(running.count)
    }

    /// The snapshot of one build (ForkParallelExport's rows)
    static func snapshot(of id: String?) -> ForkBuildSnapshot? {
        guard let id else { return nil }
        return batch.first { $0.id == id }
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

    /// The first one shown: the first still running, else the one that ended last
    private static func rows() -> (main: ForkBuildSnapshot, others: [ForkBuildSnapshot])? {
        guard !batch.isEmpty else { return nil }
        let main: ForkBuildSnapshot = batch.first(where: { $0.running })
            ?? batch.max(by: { ($0.finished ?? .distantPast) < ($1.finished ?? .distantPast) })!
        let others: [ForkBuildSnapshot] = Array(batch.filter { $0.id != main.id }.prefix(2))
        return (main, others)
    }

    private static func saveState() {
        var state = ForkBuildShared.load()
        if let r = rows(), r.main.running {
            state.current = r.main
            state.others = r.others.isEmpty ? nil : r.others
        } else {
            state.current = nil
            state.others = nil
        }
        ForkBuildShared.save(state)
    }

    private static func push(force: Bool) {
        let signature: String = batch.map { "\($0.id ?? "")\($0.stage)\($0.percent)\($0.result ?? "")" }.joined(separator: "|")
        if !force && signature == lastSignature { return }
        // the system limits updates: at most one a second unless the stage changed
        if !force && Date().timeIntervalSince(lastPushed) < 1.0 { return }
        lastPushed = Date()
        lastSignature = signature
        saveState()
        reloadWidget(force: force)
        updateActivity()
    }

    /// Widgets: on every stage, otherwise every 5 s (iOS limits widget reloads)
    private static func reloadWidget(force: Bool) {
        if !force && Date().timeIntervalSince(lastWidgetReload) < 5 { return }
        lastWidgetReload = Date()
        WidgetCenter.shared.reloadTimelines(ofKind: ForkBuildShared.widgetKind)
    }

    private static func content() -> ForkBuildActivityAttributes.ContentState? {
        guard let r = rows() else { return nil }
        let s = r.main
        return ForkBuildActivityAttributes.ContentState(stage: s.stage, progress: s.progress, finished: s.finished, result: s.result,
                                                        main: r.others.isEmpty ? nil : s,
                                                        others: r.others.isEmpty ? nil : r.others)
    }

    private static func startActivity() {
        // a Live Activity left by a build that never ended (Nyxian closed), or the last batch's
        for old in Activity<ForkBuildActivityAttributes>.activities {
            Task { await old.end(nil, dismissalPolicy: .immediate) }
        }
        activity = nil
        guard liveActivityOn, ActivityAuthorizationInfo().areActivitiesEnabled,
              let first = batch.first, let state = content() else { return }
        let attributes = ForkBuildActivityAttributes(project: first.project, kind: first.kind, started: first.started)
        do {
            activity = try Activity.request(attributes: attributes,
                                            content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60)),
                                            pushType: nil)
        } catch {
            NSLog("[fork] build Live Activity: %@", "\(error)")
        }
    }

    private static func updateActivity() {
        guard let a = activity, let state = content() else { return }
        let c = ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60))
        Task { await a.update(c) }
    }

    private static func endActivity() {
        guard let a = activity, let state = content() else { return }
        activity = nil
        let c = ActivityContent(state: state, staleDate: nil)
        // how they went stays visible for 2 minutes
        Task { await a.end(c, dismissalPolicy: .after(Date().addingTimeInterval(120))) }
    }
}
