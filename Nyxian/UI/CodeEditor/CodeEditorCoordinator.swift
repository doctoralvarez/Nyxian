/*
 SPDX-License-Identifier: LicenseRef-EPSL-1.1

 Copyright (C) 2025 - 2026 emexlab

 This file is part of Nyxian.

 Licensed under the emexLabs Public Source License, version 1.1
 (EPSL 1.1).

 Private use and modification are permitted under the license.
 Redistribution of source or binaries, modified or unmodified,
 requires prior written permission from emexLabs.

 External deployment is subject to the source-availability
 requirements and other conditions of the license.

 Provided "AS IS", without warranty, to the extent permitted by law.

 See LICENSE for the full license terms.
*/

/*
 Fork doctoralvarez/Nyxian — version 1.6.0
 Changelog:
  - 1.6.0 (2026-11-29): no live checking while .ipa exports build from the projects
    list (ForkParallelExport): it would take memory and cores from them.
  - 1.5.0 (2026-11-17): Settings › Customization › Live Issues off: no
    check while typing. The text is read on the main thread (it was read
    from a background thread). A Swift file with #Preview is checked with
    those blocks blanked out (same lines), so the missing PreviewsMacros
    plugin is not reported while you type.
  - 1.4.0 (2026-11-12): editing a Swift file of a project tells the App
    Preview panel (it pauses until the code builds again).
  - 1.3.1 (2026-11-09): every issue of the last run (failed tests) is marked.
  - 1.3.0 (2026-11-09): ForkSwiftCrashGuard — the Swift compiler runs inside
    Nyxian, so code that crashes it closed the app, again at every launch (the
    tabs reopen). A type that inherits from itself (e.g. "class
    ObservableObject: ObservableObject") is caught first and marked, without
    asking the compiler; and if Nyxian closed while checking a project, live
    checking of that project is paused for the next session.
  - 1.2.0 (2026-11-08): .py files: syntax errors and warnings from Python
    itself (nyxian_jedi) and the line the last run ended with an error on.
  - 1.1.0 (2026-11-07): also forwards edits to the parameter help.
  - 1.0.0 (2026-11-07): forwards text and selection changes to the code
    completion controller.
*/

import Foundation
import UIKit
import Runestone
import MobileDevelopmentKit

class CodeEditorCoordinator: NSObject, TextViewDelegate {
    private(set) weak var parent: CodeEditorViewController?
    private var entries: [CFIndex:(NeoButton?,UIView?)] = [:]
    
    private(set) var isProcessing: Bool = false
    private(set) var isInvalidated: Bool = false
    private(set) var needsAnotherProcess: Bool = false

    private(set) var debounce: LDEDebouncer?
    private(set) var diag: [MDKDiagnostic] = []
    private let vtkey: [MDKDiagnosticLevel:(String,UIColor)] = [
        .note: ("info.circle.fill", UIColor.systemBlue.withAlphaComponent(0.3)),
        .warning: ("exclamationmark.triangle.fill", UIColor.systemOrange.withAlphaComponent(0.3)),
        .error: ("xmark.octagon.fill", UIColor.systemRed.withAlphaComponent(0.3)),
        .fatal: ("xmark.octagon.fill", UIColor.systemRed.withAlphaComponent(0.3))
    ]
    
    /* fork: .py files are checked by Python itself (nyxian_jedi), and the line
       a run ended with an error on is marked */
    private(set) var isPython = false
    private var pythonObserver: NSObjectProtocol?
    
    init(parent: CodeEditorViewController) {
        self.parent = parent
        super.init()
        self.isPython = parent.file.fileURL?.pathExtension.lowercased() == "py"
        guard self.parent?.languageServer != nil || isPython else { return }
        self.debounce = LDEDebouncer(delay: isPython ? 0.8 : 1.5, with: DispatchQueue.main, withTarget: self, with: #selector(typecheckCode))
        if isPython {
            pythonObserver = NotificationCenter.default.addObserver(forName: ForkPythonIssues.changed, object: nil, queue: .main) { [weak self] _ in
                self?.typecheckCode()
            }
        }
        if let textView = self.parent?.textView {
            self.textViewDidChange(textView)
        }
    }
    
    deinit {
        if let pythonObserver { NotificationCenter.default.removeObserver(pythonObserver) }
    }
    
    private func checkPython() {
        guard let parent = self.parent, let url = parent.file.fileURL else { return }
        let text = parent.textView.text
        self.isProcessing = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var found: [MDKDiagnostic] = []
            func diagnostic(_ line: Int, _ column: Int, _ level: MDKDiagnosticLevel, _ message: String) -> MDKDiagnostic {
                var location = MDKSourceLocation()
                location.isValid = true
                location.line = CFIndex(line)
                location.column = CFIndex(column)
                return MDKDiagnostic(type: .file, level: level, mainSource: url.path, fileSourceLocation: MDKFileSourceLocation(fileURL: url, with: location), message: message)
            }
            for problem in ForkPythonJedi.shared.problems(source: text, path: url.path) ?? [] {
                found.append(diagnostic(problem.0, problem.1, problem.2 ? .error : .warning, problem.3))
            }
            for issue in ForkPythonIssues.runtimeIssues(for: url) {
                found.append(diagnostic(issue.line, 1, .error, issue.message + " (last run)"))
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.diag = found
                self.updateDiag()
            }
        }
    }
    
    @objc func typecheckCode() {
        if isPython {
            checkPython()
            return
        }
        /* fork: Live Issues off: the compiler does not check while typing */
        if !(UserDefaults.standard.object(forKey: "fork.liveIssues") as? Bool ?? true) {
            self.diag = []
            self.updateDiag()
            return
        }
        /* fork 1.6: paused while .ipa exports build from the projects list (memory and cores) */
        if ForkParallelExport.isActive {
            self.diag = []
            self.updateDiag()
            return
        }
        /* fork: the text is read here, on the main thread */
        let mainText: String = self.parent?.textView.text ?? ""
        self.isProcessing = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            guard let parent = self.parent else { return }
            guard let server = parent.languageServer else { return }
            
            parent.project?.projectConfig.reloadIfNeeded()
            let flags: [String] = parent.isReadOnly ? NXProjectConfig.sdkCompilerFlags() ?? [] : parent.project?.projectConfig.compilerFlags ?? []
            
            if parent.file.isSwift {
                let swiftFies: [String] = LDEFilesFinder(parent.project?.url.path, ["swift"], ["Resources", "Config"])
                /* fork: #Preview blocks blanked out (no PreviewsMacros plugin here) */
                let current = ForkPreviewStripping.blankingPreviews(mainText) ?? mainText
                /* fork: code that makes the compiler crash takes Nyxian with it (it runs inside the app) */
                let projectPath = parent.project?.url.path ?? (parent.file.fileURL?.path ?? "")
                let problem = ForkSwiftCrashGuard.selfInheritance(current: current, currentPath: parent.file.fileURL?.path, files: swiftFies)
                ForkSwiftCrashGuard.setBlocked(projectPath, problem != nil)
                if let problem {
                    DispatchQueue.main.async {
                        self.diag = ForkSwiftCrashGuard.diagnostics(for: problem, in: parent.file.fileURL)
                        self.updateDiag()
                    }
                    return
                }
                guard !ForkSwiftCrashGuard.isPaused(projectPath) else {
                    DispatchQueue.main.async {
                        self.diag = []
                        self.updateDiag()
                    }
                    return
                }
                ForkSwiftCrashGuard.begin(projectPath)
                server.reparseFile(current, withArgs: (parent.project?.projectConfig.swiftFlags ?? []) + swiftFies)
                ForkSwiftCrashGuard.end()
            } else if parent.file.isClang {
                server.reparseFile(mainText, withArgs: flags)
            }
            let diag = self.parent?.languageServer?.getDiagnostics() ?? []
            
            DispatchQueue.main.async {
                self.diag = diag
                self.updateDiag()
            }
        }
    }
    
    func textViewDidChange(_ textView: TextView) {
        if(!textView.text.isEmpty) {
            self.parent?.document?.updateChangeCount(.done)
        }
        /* fork: the App Preview pauses while the Swift code changes */
        if let parent = self.parent, parent.file.isSwift, let project = parent.project {
            NotificationCenter.default.post(name: ForkAppPreview.codeChanged, object: project.url.path)
        }
        /* fork: suggestions follow every edit, also in files without a language server */
        self.parent?.completion?.textDidChange()
        self.parent?.signatureHelp?.textDidChange()
        guard self.parent?.languageServer != nil || isPython else { return }
        /* the line of the last run's error is no longer where it was */
        if isPython, let url = self.parent?.file.fileURL, ForkPythonIssues.runtimeIssue(for: url) != nil {
            ForkPythonIssues.clearRuntime(for: url)
        }
        if !self.isInvalidated {
            self.isInvalidated = true
            for item in self.entries {
                UIView.animate(withDuration: 0.3) {
                    item.value.1?.backgroundColor = UIColor.systemGray.withAlphaComponent(0.3)
                    item.value.0?.backgroundColor = UIColor.systemGray.withAlphaComponent(1.0)
                    item.value.0?.isUserInteractionEnabled = false
                    item.value.0?.errorview?.alpha = 0.0
                } completion: { _ in
                    item.value.0?.errorview?.removeFromSuperview()
                }
            }
        }
        
        self.redrawDiag()
        
        if self.isProcessing {
            self.needsAnotherProcess = true
            return
        }
        
        self.debounce?.debounce()
    }
    
    var isAutoIndenting = false
    
    func textViewDidChangeSelection(_ textView: TextView) {
        self.parent?.completion?.selectionDidChange()
        self.parent?.signatureHelp?.selectionDidChange()
        if self.isInvalidated {
            self.debounce?.debounce()
        }
    }
    
    func redrawDiag() {
        guard let parent = self.parent else { return }
        
        if !self.entries.isEmpty {
            for item in self.entries {
                guard let rect = parent.textView.rectForLine(Int(item.key)) else {
                    UIView.animate(withDuration: 0.3, animations: {
                        item.value.0?.alpha = 0
                        item.value.1?.alpha = 0
                    }, completion: { _ in
                        item.value.0?.removeFromSuperview()
                        item.value.1?.removeFromSuperview()
                        self.entries.removeValue(forKey: item.key)
                    })
                    return
                }
                item.value.0?.frame = CGRect(x: 0, y: rect.origin.y, width: parent.textView.gutterWidth, height: rect.height)
                item.value.1?.frame = CGRect(x: 0, y: rect.origin.y, width: parent.textView.bounds.size.width, height: rect.height)
            }
        }
    }
    
    func updateDiag() {
        guard let parent = self.parent else { return }
        if !self.entries.isEmpty {
            UIView.animate(withDuration: 0.3, animations: {
                for item in self.entries {
                    item.value.0?.alpha = 0
                    item.value.1?.alpha = 0
                }
            }, completion: { _ in
                for item in self.entries {
                    item.value.0?.removeFromSuperview()
                    item.value.1?.removeFromSuperview()
                }
                self.entries.removeAll()
                self.updateDiag()
            })
            return
        }
        
        for item in diag {
            guard self.entries[item.fileSourceLocation.location.line] == nil else { continue }
            self.entries[item.fileSourceLocation.location.line] = (nil, nil)
            
            guard let rect = parent.textView.rectForLine(Int(item.fileSourceLocation.location.line)) else { continue }
            guard let properties: (String,UIColor) = self.vtkey[item.level] else { continue }
            
            let view: UIView = UIView(frame: CGRect(x: 0, y: rect.origin.y, width: 3000, height: rect.height))
            view.backgroundColor = properties.1
            view.isUserInteractionEnabled = false
            
            let button = NeoButton(frame: CGRect(x: 0, y: rect.origin.y, width: parent.textView.gutterWidth, height: rect.height))
            button.backgroundColor = properties.1.withAlphaComponent(1.0)
            let configuration: UIImage.SymbolConfiguration = UIImage.SymbolConfiguration(pointSize: parent.textView.theme.lineNumberFont.pointSize)
            let image = UIImage(systemName: properties.0, withConfiguration: configuration)
            button.setImage(image, for: .normal)
            button.imageView?.tintColor = LDETheme.currentTheme?.gutterBackgroundColor
            
            var widthConstraint: NSLayoutConstraint?
            
            button.setAction { [weak self, weak button, weak parent] in
                guard let self = self, let button = button, let parent = parent else { return }
                button.stateview = !button.stateview
                
                if button.stateview {
                    let shift: CGFloat = parent.textView.gutterWidth
                    let finalWidth = (parent.textView.bounds.width) / 1.5
                    let modHeight = rect.height + 10
                    
                    let preview = ErrorPreview(
                        parent: self,
                        frame: CGRect.zero,
                        message: item.message,
                        color: properties.1,
                        minH: modHeight
                    )
                    preview.translatesAutoresizingMaskIntoConstraints = false
                    button.errorview = preview
                    preview.alpha = 0
                    
                    if let textView = self.parent?.textView {
                        textView.addSubview(preview)
                        
                        widthConstraint = preview.widthAnchor.constraint(equalToConstant: 0)
                        NSLayoutConstraint.activate([
                            preview.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: shift),
                            preview.topAnchor.constraint(equalTo: textView.topAnchor, constant: rect.origin.y),
                            widthConstraint!
                        ])
                        
                        textView.layoutIfNeeded()
                        
                        UIView.animate(
                            withDuration: 0.5,
                            delay: 0,
                            usingSpringWithDamping: 0.8,
                            initialSpringVelocity: 0.5,
                            options: [.curveEaseOut],
                            animations: {
                                preview.alpha = 1
                                widthConstraint!.constant = finalWidth
                                textView.layoutIfNeeded()
                            },
                            completion: nil
                        )
                    }
                } else {
                    if let preview = button.errorview {
                        UIView.animate(
                            withDuration: 0.3,
                            delay: 0,
                            options: [.curveEaseIn],
                            animations: {
                                preview.alpha = 0
                                widthConstraint!.constant = 0
                                preview.superview?.layoutIfNeeded()
                            },
                            completion: { _ in
                                preview.removeFromSuperview()
                            }
                        )
                    }
                }
            }
            
            view.alpha = 0
            button.alpha = 0
            self.entries[item.fileSourceLocation.location.line] = (button, view)
            
            if let textInputView = parent.textView.getTextInputView() {
                textInputView.addSubview(view)
                textInputView.sendSubviewToBack(view)
                textInputView.gutterContainerView.isUserInteractionEnabled = true
                textInputView.gutterContainerView.addSubview(button)
            }
            
            UIView.animate(withDuration: 0.3, animations: {
                view.alpha = 1
                button.alpha = 1
            }, completion: { _ in
                button.isUserInteractionEnabled = true
            })
        }
        
        self.isProcessing = false
        self.isInvalidated = false
        
        if self.needsAnotherProcess, let textView = self.parent?.textView {
            self.needsAnotherProcess = false
            self.textViewDidChange(textView)
        }
    }
    
    class ErrorPreview: UIView {
        var textView: UITextView
        var heigth: CGFloat = 0.0

        init(parent: CodeEditorCoordinator, frame: CGRect, message: String, color: UIColor, minH: CGFloat) {
            textView = UITextView()
            super.init(frame: .zero)

            self.backgroundColor = parent.parent?.textView.theme.gutterBackgroundColor
            self.layer.borderColor = color.withAlphaComponent(1.0).cgColor
            self.layer.borderWidth = 1
            self.layer.cornerRadius = 10
            self.layer.maskedCorners = [
                .layerMaxXMinYCorner,
                .layerMaxXMaxYCorner,
                .layerMinXMaxYCorner
            ]

            textView.translatesAutoresizingMaskIntoConstraints = false
            textView.text = message
            textView.font = parent.parent?.textView.theme.font
            textView.font = textView.font?.withSize((textView.font?.pointSize ?? 10) / 1.25)
            textView.textColor = UIColor.label
            textView.backgroundColor = .clear
            textView.isEditable = false
            textView.isScrollEnabled = false
            textView.textContainerInset = UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)

            self.addSubview(textView)

            NSLayoutConstraint.activate([
                textView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 8),
                textView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -8),
                textView.topAnchor.constraint(equalTo: self.topAnchor, constant: 8),
                textView.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -8),
                self.heightAnchor.constraint(greaterThanOrEqualToConstant: minH)
            ])
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
    
    class NeoButton: UIButton {
        var actionTap: () -> Void
        var stateview: Bool = false
        var errorview: ErrorPreview? = nil
        
        let hitTestEdgeInsets = UIEdgeInsets(top: -10, left: -10, bottom: -10, right: -10)
        
        override init(frame: CGRect) {
            self.actionTap = {}
            super.init(frame: frame)
            self.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                self.actionTap()
            }, for: UIControl.Event.touchDown)
        }
        
        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            let relativeFrame = self.bounds
            let hitFrame = relativeFrame.inset(by: hitTestEdgeInsets)
            return hitFrame.contains(point)
        }
        
        func setAction(action: @escaping () -> Void) {
            self.actionTap = action
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        override func willMove(toSuperview newSuperview: UIView?) {
            if newSuperview == nil {
                if self.stateview {
                    actionTap()
                }
            }
            super.willMove(toSuperview: newSuperview)
        }
    }
}

// MARK: - Fork: keep a compiler crash from closing Nyxian again and again

/// The Swift compiler that checks the code runs inside Nyxian: if it crashes, Nyxian closes,
/// and the reopened tabs make it crash again. This guard stops that loop.
enum ForkSwiftCrashGuard {
    struct SelfInheritance {
        let path: String
        let line: Int
        let name: String
    }
    
    private static let runningKey = "fork.swiftcheck.running"
    private static var paused: Set<String> = []
    private static var announced = false
    private static let lock = NSLock()
    
    /// Checked once per launch: a check that never ended means Nyxian closed during it.
    private static let interrupted: String? = {
        let value = UserDefaults.standard.string(forKey: runningKey)
        UserDefaults.standard.removeObject(forKey: runningKey)
        return value
    }()
    
    /// Projects whose code would crash the compiler right now (found by the last check).
    private static var blocked: Set<String> = []
    
    static func setBlocked(_ project: String, _ value: Bool) {
        lock.lock(); defer { lock.unlock() }
        if value { blocked.insert(project) } else { blocked.remove(project) }
    }
    
    /// Completion and other compiler calls stay away from such a project.
    static func avoidCompiler(_ project: String) -> Bool {
        if isPaused(project) { return true }
        lock.lock(); defer { lock.unlock() }
        return blocked.contains(project)
    }
    
    static func isPaused(_ project: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        if let interrupted, interrupted == project, !paused.contains(project) {
            paused.insert(project)
            if !announced {
                announced = true
                DispatchQueue.main.async {
                    NXAlertDiagnosticPresenter.notifyUser(with: .warning, withMessage: "Nyxian closed while checking this project's Swift code, so live checking is off for it until Nyxian restarts. Building still shows the errors.", withDelay: 1.0)
                }
            }
        }
        return paused.contains(project)
    }
    
    static func begin(_ project: String) {
        _ = interrupted
        UserDefaults.standard.set(project, forKey: runningKey)
    }
    
    static func end() {
        UserDefaults.standard.removeObject(forKey: runningKey)
    }
    
    private static let declaration = try! NSRegularExpression(pattern: "^\\s*(?:@\\w+(?:\\([^)]*\\))?\\s+)*(?:(?:public|internal|private|fileprivate|open|final|indirect)\\s+)*(?:class|struct|enum|protocol|actor)\\s+([A-Za-z_][A-Za-z0-9_]*)\\s*(?:<[^>]*>)?\\s*:\\s*([^{]*)", options: [.anchorsMatchLines])
    
    /// A type whose inheritance list names the type itself.
    static func selfInheritance(current: String, currentPath: String?, files: [String]) -> SelfInheritance? {
        var sources: [(String, String)] = []
        if let currentPath { sources.append((currentPath, current)) }
        for file in files where file != currentPath {
            if let text = try? String(contentsOfFile: file, encoding: .utf8) { sources.append((file, text)) }
        }
        for (path, text) in sources {
            let ns = text as NSString
            for match in declaration.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let name = ns.substring(with: match.range(at: 1))
                var clause = ns.substring(with: match.range(at: 2))
                if let whereRange = clause.range(of: " where ") { clause = String(clause[..<whereRange.lowerBound]) }
                let parents = clause.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                if parents.contains(name) {
                    let line = ns.substring(to: match.range.location).reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
                    return SelfInheritance(path: path, line: line, name: name)
                }
            }
        }
        return nil
    }
    
    static func diagnostics(for problem: SelfInheritance, in file: URL?) -> [MDKDiagnostic] {
        let message = "\"\(problem.name)\" inherits from itself (the name hides the type it should use, e.g. ObservableObject or View): rename it — the compiler is not run on this code because it would close Nyxian"
        guard let file, file.resolvingSymlinksInPath().path == URL(fileURLWithPath: problem.path).resolvingSymlinksInPath().path else {
            DispatchQueue.main.async {
                NXAlertDiagnosticPresenter.notifyUser(with: .error, withMessage: "\(URL(fileURLWithPath: problem.path).lastPathComponent), line \(problem.line): \(message)", withDelay: 0.0)
            }
            return []
        }
        var location = MDKSourceLocation()
        location.isValid = true
        location.line = CFIndex(problem.line)
        location.column = 1
        return [MDKDiagnostic(type: .file, level: .error, mainSource: file.path, fileSourceLocation: MDKFileSourceLocation(fileURL: file, with: location), message: message)]
    }
}
