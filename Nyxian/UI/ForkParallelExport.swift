/*
 Fork doctoralvarez/Nyxian — version 1.0.1
 Changelog:
  - 1.0.1 (2026-11-29): "Live checking and previews are back on" (and
    "…paused…") is no longer an alert: it closed the save / share sheet of
    the .ipa that had just ended before you could use it. It is now a line
    above the export rows (the "back on" one goes after a few seconds).
  - 1.0.0 (2026-11-29): up to 3 .ipa exports at once from the projects list
    (hold a project › Export .ipa › Export, then the same with others).
    Each one is a row above the projects: name, stage, percentage and a bar,
    with Cancel; when it ends, Share (or the issues). A fourth waits in the
    queue, and so does one whose project (or widget) another export is
    building. From the first one until the last ends, live checking of the
    code and the App Preview / live previews are paused, so the exports
    have the memory and the cores. The Live Activity and the Build widget
    show every export.
*/

import UIKit

/// The .ipa exports started from the projects list, built side by side (main thread)
enum ForkParallelExport {
    static let maxParallel = 3
    static let changed = Notification.Name("ForkParallelExportChanged")

    enum State { case queued, building, succeeded, failed, cancelled }

    final class Job {
        let project: NXProject
        let name: String
        /// the project and the extensions built into it (two exports must not build one at once)
        let paths: Set<String>
        var state: State = .queued
        var liveID: String? = nil
        weak var builder: NXBuilder?
        /// read by the build thread
        var cancelled: Bool {
            get { os_unfair_lock_lock(&lock); defer { os_unfair_lock_unlock(&lock) }; return _cancelled }
            set { os_unfair_lock_lock(&lock); _cancelled = newValue; os_unfair_lock_unlock(&lock) }
        }
        private var _cancelled = false
        private var lock = os_unfair_lock()

        init(project: NXProject) {
            self.project = project
            self.name = project.projectConfig.displayName ?? (project.url as URL).lastPathComponent
            var paths: Set<String> = [(project.url as URL).standardizedFileURL.path]
            for ext in ForkEmbeddedExtensions.embedded(in: project) {
                paths.insert((ext.url as URL).standardizedFileURL.path)
            }
            self.paths = paths
        }

        /// 0…1 as the Live Activity shows it
        var progress: Double {
            switch state {
            case .queued: return 0
            case .building: return ForkBuildLive.snapshot(of: liveID)?.progress ?? 0
            default: return 1
            }
        }

        var statusText: String {
            switch state {
            case .queued: return "Waiting (up to \(ForkParallelExport.maxParallel) at once)"
            case .building:
                if cancelled { return "Cancelling…" }
                guard let s = ForkBuildLive.snapshot(of: liveID) else { return "Preparing" }
                return "\(ForkBuildShared.stageTitle(s)) · \(s.percent)%"
            case .succeeded: return ".ipa ready"
            case .failed: return "Did not build"
            case .cancelled: return "Cancelled"
            }
        }
    }

    private(set) static var jobs: [Job] = []

    /// 1.0.1: the line above the rows (paused / back on)
    private(set) static var notice: String? = nil
    private static var noticeGeneration = 0
    private static func setNotice(_ text: String, for seconds: Double?) {
        notice = text
        noticeGeneration += 1
        let generation = noticeGeneration
        NotificationCenter.default.post(name: changed, object: nil)
        guard let seconds else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            guard generation == noticeGeneration else { return }
            notice = nil
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    /// Exports building now (read by the build threads too)
    static var runningCount: Int {
        os_unfair_lock_lock(&countLock); defer { os_unfair_lock_unlock(&countLock) }
        return _running
    }
    private static var _running = 0
    private static var countLock = os_unfair_lock()
    private static func addRunning(_ n: Int) {
        os_unfair_lock_lock(&countLock); _running += n; os_unfair_lock_unlock(&countLock)
    }

    /// From the first export until the last one ends: no live checking, no previews
    static var isActive: Bool {
        jobs.contains { $0.state == .queued || $0.state == .building }
    }

    // MARK: start, cancel, end

    static func start(project: NXProject) {
        let path = (project.url as URL).standardizedFileURL.path
        if jobs.contains(where: { ($0.state == .queued || $0.state == .building) && ($0.project.url as URL).standardizedFileURL.path == path }) {
            NXAlertDiagnosticPresenter.notifyUser(with: .note, withMessage: "\"\(project.projectConfig.displayName ?? "This project")\" is already being exported", withDelay: 0.0)
            return
        }
        let wasActive = isActive
        /* the results of earlier exports make room */
        jobs.removeAll { $0.state == .cancelled }
        let job = Job(project: project)
        jobs.append(job)
        if !wasActive {
            /* 1.0.1: a line above the rows, not an alert */
            setNotice("Live checking and previews are paused while the .ipa are built", for: nil)
        }
        NotificationCenter.default.post(name: changed, object: nil)
        NXDocumentManager.shared().saveAll {
            DispatchQueue.main.async { pump() }
        }
    }

    static func cancel(_ job: Job) {
        switch job.state {
        case .queued:
            job.state = .cancelled
            jobs.removeAll { $0 === job }
            ended()
        case .building:
            job.cancelled = true
        default:
            jobs.removeAll { $0 === job }
        }
        NotificationCenter.default.post(name: changed, object: nil)
    }

    static func remove(_ job: Job) {
        guard job.state != .queued && job.state != .building else { return }
        jobs.removeAll { $0 === job }
        NotificationCenter.default.post(name: changed, object: nil)
    }

    static func share(_ job: Job) {
        guard job.state == .succeeded else { return }
        ForkCleanExport.shareIPA(job.project)
        remove(job)
    }

    static func showIssues(_ job: Job, from presenter: UIViewController) {
        let loggerView = UINavigationController(rootViewController: UIDebugViewController(project: job.project))
        loggerView.modalPresentationStyle = .formSheet
        presenter.present(loggerView, animated: true)
        remove(job)
    }

    /// Starts the queued exports that can run now
    private static func pump() {
        for job in jobs where job.state == .queued {
            guard runningCount < maxParallel else { break }
            let busy = jobs.contains { $0.state == .building && !$0.paths.isDisjoint(with: job.paths) }
            if busy { continue }
            launch(job)
        }
    }

    private static func launch(_ job: Job) {
        job.state = .building
        addRunning(1)
        let id = ForkBuildLive.begin(project: job.name, buildType: .export) { [weak job] in
            job?.builder?.phaseRunner.forkProgress ?? 0
        }
        job.liveID = id
        ForkBackgroundBuild.begin(id: id, name: job.name, kind: "export")
        NotificationCenter.default.post(name: changed, object: nil)
        NXBuilder.buildProject(withProject: job.project, buildType: .export, job: job) { result, _ in
            DispatchQueue.main.async {
                addRunning(-1)
                let cancelled = job.cancelled
                job.state = cancelled ? .cancelled : (result ? .succeeded : .failed)
                ForkBackgroundBuild.finish(id: id, result: result, cancelled: cancelled)
                ForkBuildLive.finish(id: id, result: result, cancelled: cancelled)
                if cancelled { jobs.removeAll { $0 === job } }
                if job.state == .succeeded { offerShare(job) }
                pump()
                ended()
                NotificationCenter.default.post(name: changed, object: nil)
            }
        }
    }

    /// The share sheet at once when nothing else is on screen; otherwise its row's Share
    private static func offerShare(_ job: Job) {
        guard UIApplication.shared.applicationState == .active,
              let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController,
              root.presentedViewController == nil else { return }
        share(job)
    }

    private static func ended() {
        guard !isActive else { return }
        /* 1.0.1: not an alert: it closed the share sheet of the .ipa that had just ended */
        setNotice("Live checking and previews are back on", for: 6)
    }
}

// MARK: - the rows above the projects

/// One row per export, as the projects list's table header
final class ForkParallelExportTray: UIView {
    private weak var tableView: UITableView?
    private weak var host: UIViewController?
    private let stack = UIStackView()
    private var timer: Timer?
    private var rows: [ObjectIdentifier: Row] = [:]
    private let noticeLabel = UILabel()

    /// Shows the rows in this table's header while there are exports
    static func install(in host: UITableViewController) {
        let tray = ForkParallelExportTray()
        tray.tableView = host.tableView
        tray.host = host
        NotificationCenter.default.addObserver(tray, selector: #selector(refresh), name: ForkParallelExport.changed, object: nil)
        objc_setAssociatedObject(host, &trayKey, tray, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        tray.refresh()
    }
    private static var trayKey: UInt8 = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        noticeLabel.font = .preferredFont(forTextStyle: .footnote)
        noticeLabel.textColor = .secondaryLabel
        noticeLabel.numberOfLines = 0
        stack.addArrangedSubview(noticeLabel)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        timer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func refresh() {
        guard let tableView else { return }
        let jobs = ForkParallelExport.jobs
        /* 1.0.1: the paused / back-on line on top */
        noticeLabel.text = ForkParallelExport.notice
        noticeLabel.isHidden = ForkParallelExport.notice == nil
        /* rows: the same order as the exports (after the line) */
        let ids = Set(jobs.map { ObjectIdentifier($0) })
        for (id, row) in rows where !ids.contains(id) {
            row.removeFromSuperview()
            rows[id] = nil
        }
        for (index, job) in jobs.enumerated() {
            let id = ObjectIdentifier(job)
            let row: Row
            if let existing = rows[id] {
                row = existing
            } else {
                row = Row(job: job, host: host)
                rows[id] = row
            }
            if stack.arrangedSubviews.firstIndex(of: row) != index + 1 {
                stack.removeArrangedSubview(row)
                stack.insertArrangedSubview(row, at: min(index + 1, stack.arrangedSubviews.count))
            }
            row.update()
        }

        if jobs.isEmpty && ForkParallelExport.notice == nil {
            if tableView.tableHeaderView === self {
                tableView.tableHeaderView = nil
            }
            timer?.invalidate()
            timer = nil
            return
        }
        if ForkParallelExport.isActive, timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self else { return }
                for row in self.rows.values { row.update() }
                if !ForkParallelExport.isActive { self.timer?.invalidate(); self.timer = nil }
            }
        }
        /* a table header keeps the height of its frame */
        let width = tableView.bounds.width
        frame.size.width = width
        let height = systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                                             withHorizontalFittingPriority: .required,
                                             verticalFittingPriority: .fittingSizeLevel).height
        if frame.height != height || tableView.tableHeaderView !== self {
            frame = CGRect(x: 0, y: 0, width: width, height: height)
            tableView.tableHeaderView = self
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let tableView, abs(tableView.bounds.width - frame.width) > 0.5 {
            DispatchQueue.main.async { [weak self] in self?.refresh() }
        }
    }

    /// name, status, bar and a button (Cancel / Share / issues / close)
    private final class Row: UIView {
        let job: ForkParallelExport.Job
        weak var host: UIViewController?
        private let icon = UIImageView()
        private let name = UILabel()
        private let status = UILabel()
        private let bar = UIProgressView(progressViewStyle: .default)
        private let button = UIButton(type: .system)
        private let close = UIButton(type: .system)

        init(job: ForkParallelExport.Job, host: UIViewController?) {
            self.job = job
            self.host = host
            super.init(frame: .zero)
            backgroundColor = .secondarySystemGroupedBackground
            layer.cornerRadius = 12
            layer.cornerCurve = .continuous

            icon.contentMode = .scaleAspectFit
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
            name.font = .preferredFont(forTextStyle: .headline)
            name.text = job.name
            status.font = .preferredFont(forTextStyle: .caption1)
            status.textColor = .secondaryLabel
            status.font = UIFont.monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .caption1).pointSize, weight: .regular)
            bar.trackTintColor = .systemFill
            button.addAction(UIAction { [weak self] _ in self?.tapped() }, for: .touchUpInside)
            close.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            close.tintColor = .tertiaryLabel
            close.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                ForkParallelExport.remove(self.job)
            }, for: .touchUpInside)

            let texts = UIStackView(arrangedSubviews: [name, status, bar])
            texts.axis = .vertical
            texts.spacing = 4
            texts.setCustomSpacing(6, after: status)
            let line = UIStackView(arrangedSubviews: [icon, texts, button, close])
            line.alignment = .center
            line.spacing = 12
            line.translatesAutoresizingMaskIntoConstraints = false
            addSubview(line)
            NSLayoutConstraint.activate([
                icon.widthAnchor.constraint(equalToConstant: 26),
                line.topAnchor.constraint(equalTo: topAnchor, constant: 10),
                line.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
                line.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
                line.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10)
            ])
            button.setContentHuggingPriority(.required, for: .horizontal)
            close.setContentHuggingPriority(.required, for: .horizontal)
        }

        required init?(coder: NSCoder) { fatalError() }

        func update() {
            status.text = job.statusText
            let p = Float(job.progress)
            if abs(bar.progress - p) > 0.001 { bar.setProgress(p, animated: true) }
            let symbol: String
            let color: UIColor
            var title: String
            switch job.state {
            case .queued: symbol = "clock.fill"; color = .secondaryLabel; title = "Cancel"
            case .building: symbol = "hammer.fill"; color = .systemPurple; title = job.cancelled ? "" : "Cancel"
            case .succeeded: symbol = "checkmark.circle.fill"; color = .systemGreen; title = "Share"
            case .failed: symbol = "exclamationmark.triangle.fill"; color = .systemRed; title = "Issues"
            case .cancelled: symbol = "xmark.circle.fill"; color = .secondaryLabel; title = ""
            }
            icon.image = UIImage(systemName: symbol)
            icon.tintColor = color
            bar.progressTintColor = color
            bar.isHidden = job.state != .building && job.state != .queued
            button.setTitle(title, for: .normal)
            button.isHidden = title.isEmpty
            button.tintColor = (job.state == .building || job.state == .queued) ? .systemRed : .tintColor
            close.isHidden = job.state == .building || job.state == .queued
        }

        private func tapped() {
            switch job.state {
            case .queued, .building: ForkParallelExport.cancel(job)
            case .succeeded: ForkParallelExport.share(job)
            case .failed:
                if let host { ForkParallelExport.showIssues(job, from: host) }
            case .cancelled: ForkParallelExport.remove(job)
            }
            update()
        }
    }
}
