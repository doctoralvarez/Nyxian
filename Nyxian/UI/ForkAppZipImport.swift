/*
 Fork doctoralvarez/Nyxian — version 1.9.0
 Changelog:
  - 1.9.0 (2026-12-30 16:57 America/Mazatlan): the "Imported" window has Export .ipa between Subir a Connect and
    OK: the same Export .ipa window as the projects list's hold menu (checks, version, Export).
  - 1.8.1 (2026-12-28 12:40 America/Mazatlan): a folder with an @main App (or app delegate) is the app,
    even when its code mentions a Safari, share or widget API (Extensionizer writes the code of a Safari
    handler for its exported projects: its zip said "No app was found").
  - 1.8.0 (2026-12-27 16:52 America/Mazatlan): Safari web extensions (com.apple.Safari.web-extension): a folder whose
    Info-extra.plist / Info.plist declares that point, or whose code uses SFExtensionMessageKey, is imported
    as an extension of the app (its NSExtension and Resources kept), not as shared code. Needs proper testing.
  - 1.7.0 (2026-12-20 18:25 America/Mazatlan): C, C++ and Objective-C sources. They (and their headers) were
    copied into Resources, which is never compiled ("undefined symbol" at the
    link); now they keep their folders at the project's root, like the Swift
    files. When the zip is a Nyxian project with such code, the C, C++ and
    linker flags of its Config/Project.plist are used too (its -I folders and
    -D definitions); -lc++ is added when there is C++. Replace also removes
    the copies an earlier import left in Resources. What is inside the zip's
    own Resources folder stays a resource.
  - 1.6.0 (2026-12-20 16:50 America/Mazatlan): a zip whose projects already exist is imported over them
    right away (Replace: Swift files replaced; Config, bundle ID, name, icon and
    extensions stay; new parts are created): no Import / Replace questions,
    only the result with OK and Subir a Connect. A zip of new projects still
    shows what it will create first.
  - 1.5.0 (2026-12-20 15:55 America/Mazatlan): faster from Claude's zip to App Store Connect.
    The import button is a menu: "Importar <newest zip>" of a zips folder you
    choose once (subfolders too, newest first), Choose Zip… (opens in the
    folder of the last zip; the original zip is copied, never touched), and
    the folder setting. After an import, "Subir a Connect" sends the imported
    app (Preflight, then Xcode → App Store Connect) right from the alert.
  - 1.4.2 (2026-12-09 18:46 America/Mazatlan): a folder that is an Xcode copy of the
    app (it has a project.yml, an .xcodeproj, an .xcworkspace or a
    .github folder, e.g. "DuplicaPantalla_GitHub" with App / Extension /
    Compartido) is left out when the zip also has the Nyxian folders next to
    it: it made a second app (named "App").
  - 1.4.1 (2026-12-09 18:35 America/Mazatlan): names and owners in zips of several apps.
    * An app folder with a generic name ("App", "Application", "Main",
      "Sources"…) takes the name of the zip or folder it came in
      ("DuplicaPantalla_v1_3.zip" › App → "DuplicaPantalla"); an extension
      with a generic name ("Extension", "Widget", "Share"…) becomes
      <app><name> ("DuplicaPantallaExtension"), so projects of different
      apps do not get the same name.
    * An extension that came as a zip or folder of its own, next to several
      apps (Emisor.zip beside DuplicaPantalla.zip and other apps), was left
      out; it now goes to the app it belongs to: the one whose name it
      starts with, or the one with the same CFBundleDisplayName, the same
      App Group, or the same Swift file names (ProtocoloDP.swift).
  - 1.4.0 (2026-12-09 17:32 America/Mazatlan): Broadcast Upload extensions (ReplayKit).
    A folder is one when its Info-extra.plist says
    com.apple.broadcast-services-upload, or else when its Swift code imports
    ReplayKit and inherits RPBroadcastSampleHandler (it was taken for shared
    code, or forced to be a widget). Its project gets the NSExtension block
    (point, principal class SampleHandler — or the @objc name of its class —
    and NSExtensionAttributes › RPBroadcastProcessMode = SampleBuffer) with
    the folder's own NSExtension merged over it in depth (yours wins), and it
    is turned on in the app's Export › Extensions like a widget. A widget's
    Info-extra.plist no longer gets its point overwritten, and an
    extension's project is named after its folder, not after the app's
    CFBundleDisplayName it may carry.
  - 1.3.2 (2026-12-06): Replace no longer drops the project's entitlements
    (Increased Memory Limit, Extended Virtual Addressing, App Groups…) when
    the zip brings an AppEntitlements.plist without them: the zip's keys are
    added on top of the ones the project had.
  - 1.3.1 (2026-12-01): folders whose name ends in a version
    ("MiAnalisis_v2.17.2", from the zips inside the zip) were taken for
    bundles ("extension" 2) and skipped, so a zip of several app zips became
    one project. Only bundle-like folders (.xcassets, .xcodeproj, .lproj…)
    are skipped now.
  - 1.3.0 (2026-12-01): several apps in one zip. Zips inside the zip are
    opened too, and every app found (a zip or folder of its own, or app
    folders side by side) is imported with its own widget and Share
    extension (matched by name to their app); the summary groups them by
    app, Replace / Keep Both applies to each, and an app that fails does not
    stop the others.
  - 1.2.1 (2026-12-01): the Swift files go to the project's root: a folder
    that wraps all of them (e.g. "EZStats/" inside the app's folder) is left
    out of their paths, and out of the resources' paths. A zipped Nyxian
    project's own Config folder is not copied as resources (its
    AppEntitlements.plist is kept).
  - 1.2.0 (2026-11-30): the version a zip or folder name carries is left out
    of the project's name and bundle ID ("EZStats_v2.18.2" → "EZStats"; also
    "-1.0", " v3", " (1)", GitHub's "-main" / "-master").
  - 1.1.0 (2026-11-30): when a project with the same name already exists
    (the app, the widget or the Share extension), it asks: Replace (that
    project gets the zip's files: its Swift files are replaced, resources with
    the same name overwritten, Info-extra.plist keys updated; its Config,
    bundle ID, name, icon and extensions stay), Keep Both, or Cancel.
  - 1.0.0 (2026-11-30): Projects › zipper button (or Import › "Import App from
    Zip…"): a .zip with an app's files (Swift, Info.plist, entitlements,
    assets, resources) becomes a Nyxian project. When the zip holds several
    folders, the app, its widget extension and its Share extension are told
    apart by their code (@main App, WidgetBundle / Widget, the Share view
    controller) and by their Info.plist, and each one becomes its own project
    with the Config and Resources folders a new project has; the widget and
    the Share extension are turned on in the app's Export › Extensions.
    Folders of code shared by them (no @main) go into each project. Before
    anything is created, a summary shows what was found.
*/

import UIKit
import UniformTypeIdentifiers

enum ForkAppZipImport {
    enum Kind: String {
        case app = "App"
        case widget = "Widget"
        case share = "Share"
        case broadcast = "Broadcast Upload"
        case safari = "Safari Web Extension"

        /// 1.8: the kinds that go into the app as PlugIns/<Name>.appex
        var isExtension: Bool { self == .widget || self == .share || self == .broadcast || self == .safari }
        var suffix: String {
            switch self {
            case .widget: return "Widget"
            case .broadcast: return "Broadcast"
            case .safari: return "SafariExtension"
            default: return "Share"
            }
        }
        case shared = "Shared code"
    }

    struct Part {
        let folder: URL
        var name: String
        var kind: Kind
        let swiftCount: Int
    }

    struct Plan {
        let root: URL
        /// one app (the whole zip) or an app plus extensions and shared code
        var parts: [Part]
        var notes: [String]
    }

    /// 1.3: every app found in the zip (its own zips included)
    struct Batch {
        let temp: URL
        var plans: [Plan]
        var notes: [String]
    }

    enum ImportError: LocalizedError {
        case unreadable
        case noSwift
        case noApp
        case creationFailed(String)

        var errorDescription: String? {
            switch self {
            case .unreadable: return "The zip could not be opened."
            case .noSwift: return "The zip has no Swift files."
            case .noApp: return "No app was found: none of the folders has an @main App (or app delegate)."
            case .creationFailed(let name): return "Nyxian could not create the project \"\(name)\"."
            }
        }
    }

    private static let skippedFolders: Set<String> = ["__MACOSX", ".git", "xcuserdata", "DerivedData", "build", ".build", ".swiftpm", "Pods"]
    private static func skipped(_ url: URL) -> Bool {
        let name = url.lastPathComponent
        if name.hasPrefix(".") || skippedFolders.contains(name) { return true }
        return ["xcodeproj", "xcworkspace", "xcscheme"].contains(url.pathExtension)
    }

    private static func isDirectory(_ url: URL) -> Bool {
        var dir: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &dir) && dir.boolValue
    }

    /// 1.3.1: a folder of files, not a bundle-like one (Assets.xcassets, X.xcodeproj…). Its "extension"
    /// is not looked at otherwise: "MiAnalisis_v2.17.2" has the extension "2" and is still a folder
    private static let bundleExtensions: Set<String> = ["xcassets", "xcodeproj", "xcworkspace", "app", "appex", "bundle",
                                                       "framework", "xcframework", "xcdatamodeld", "xcdatamodel", "lproj",
                                                       "playground", "dSYM", "scnassets", "rcproject"]
    private static func isPlainFolder(_ url: URL) -> Bool {
        isDirectory(url) && !bundleExtensions.contains(url.pathExtension)
    }

    private static func visibleItems(_ url: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? [])
            .filter { !skipped($0) }
    }

    /// 1.7: code the clang side of the build compiles, and the headers it includes
    private static let nativeSources: Set<String> = ["c", "cpp", "m", "mm"]
    private static let nativeHeaders: Set<String> = ["h", "hh", "hpp", "inc", "modulemap"]

    /// Every file under a folder, without Xcode's own folders
    private static func files(in folder: URL) -> [URL] {
        var out: [URL] = []
        guard let e = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isDirectoryKey]) else { return [] }
        for case let url as URL in e {
            if skipped(url) { e.skipDescendants(); continue }
            if url.pathExtension == "xcassets" { e.skipDescendants(); out.append(url); continue }
            if !isDirectory(url) { out.append(url) }
        }
        return out
    }

    private static func swiftFiles(in folder: URL) -> [URL] {
        files(in: folder).filter { $0.pathExtension == "swift" }
    }

    private static func relative(_ url: URL, to root: URL) -> String {
        let r = root.standardizedFileURL.path
        let p = url.standardizedFileURL.path
        return p.hasPrefix(r + "/") ? String(p.dropFirst(r.count + 1)) : url.lastPathComponent
    }

    // MARK: what the zip holds

    static func analyze(zip: URL) throws -> Batch {
        let fm = FileManager.default
        let temp = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppZip-\(UUID().uuidString)")
        try fm.createDirectory(at: temp, withIntermediateDirectories: true)
        guard unzipArchiveAtPath(zip.path, temp.path) else {
            try? fm.removeItem(at: temp)
            throw ImportError.unreadable
        }
        /* 1.3: the zips inside (two levels): each one becomes a folder with its name */
        for _ in 0..<2 {
            let inner = files(in: temp).filter { $0.pathExtension.lowercased() == "zip" }
            if inner.isEmpty { break }
            for z in inner {
                var dest = z.deletingPathExtension()
                if fm.fileExists(atPath: dest.path) { dest = dest.deletingLastPathComponent().appendingPathComponent(dest.lastPathComponent + "-zip") }
                try? fm.createDirectory(at: dest, withIntermediateDirectories: true)
                if unzipArchiveAtPath(z.path, dest.path) { try? fm.removeItem(at: z) } else { try? fm.removeItem(at: dest) }
            }
        }
        let root = unwrap(temp)
        guard !swiftFiles(in: root).isEmpty else {
            try? fm.removeItem(at: temp)
            throw ImportError.noSwift
        }
        var notes: [String] = []
        let rootName = cleanName(root == temp ? zip.deletingPathExtension().lastPathComponent : root.lastPathComponent)
        let found = plans(in: root, name: rootName, notes: &notes)
        /* 1.4.1: two apps of the zip with one name would be two projects with one name */
        let appNames = found.compactMap { $0.parts.first(where: { $0.kind == .app })?.name }
        for dup in Set(appNames) where appNames.filter({ $0 == dup }).count > 1 {
            notes.append("The zip has \(appNames.filter { $0 == dup }.count) apps named \"\(dup)\" (two versions of one app?): each becomes its own project with that name.")
        }
        guard !found.isEmpty else {
            try? fm.removeItem(at: temp)
            throw ImportError.noApp
        }
        return Batch(temp: temp, plans: found, notes: notes)
    }

    /// a folder that only wraps another one
    private static func unwrap(_ url: URL) -> URL {
        var root = url
        while true {
            let items = visibleItems(root)
            if items.count == 1, isDirectory(items[0]), isPlainFolder(items[0]) { root = items[0] } else { break }
        }
        return root
    }

    /// The subfolders with Swift code, and what each one is
    private static func childParts(_ root: URL) -> [Part] {
        var parts: [Part] = []
        for folder in visibleItems(root) where isPlainFolder(folder) {
            let swift = swiftFiles(in: folder)
            guard !swift.isEmpty else { continue }
            parts.append(Part(folder: folder, name: cleanName(folder.lastPathComponent), kind: classify(folder, swift: swift), swiftCount: swift.count))
        }
        return parts
    }

    private static func hasLooseSwift(_ root: URL) -> Bool {
        visibleItems(root).contains { $0.pathExtension == "swift" }
    }

    /// 1.3: a folder that is a whole app project: an app folder next to its widget / Share (or another app) folder
    private static func isGroup(_ folder: URL) -> Bool {
        let inner = unwrap(folder)
        if hasLooseSwift(inner) { return false }
        let kids = childParts(inner)
        let entries = kids.filter { $0.kind != .shared }
        return kids.contains { $0.kind == .app } && entries.count >= 2
    }

    /// 1.3: every app under `root`, each with its extensions and shared code
    /// 1.4.2: a copy of the app for Xcode / GitHub (XcodeGen's project.yml, an Xcode project, a workflow)
    private static func isXcodeCopy(_ folder: URL) -> Bool {
        let fm = FileManager.default
        let inner = unwrap(folder)
        if fm.fileExists(atPath: inner.appendingPathComponent("project.yml").path) { return true }
        if fm.fileExists(atPath: inner.appendingPathComponent(".github").path) { return true }
        let items = (try? fm.contentsOfDirectory(atPath: inner.path)) ?? []
        return items.contains { $0.hasSuffix(".xcodeproj") || $0.hasSuffix(".xcworkspace") }
    }

    private static func plans(in root: URL, name: String, notes: inout [String]) -> [Plan] {
        let loose = hasLooseSwift(root)
        var children = visibleItems(root).filter { isPlainFolder($0) && !swiftFiles(in: $0).isEmpty }
        /* 1.4.2: the Xcode copy goes when the Nyxian folders are next to it */
        let xcodeCopies = children.filter { isXcodeCopy($0) }
        if !xcodeCopies.isEmpty && xcodeCopies.count < children.count {
            for c in xcodeCopies { notes.append("\"\(c.lastPathComponent)\" is a copy for Xcode / GitHub (project.yml, .xcodeproj or .github); it was left out.") }
            children.removeAll { c in xcodeCopies.contains(c) }
        }
        let groups = loose ? [] : children.filter { isGroup($0) }
        if !groups.isEmpty {
            /* app projects side by side (folders, or zips that were opened) */
            var out: [Plan] = []
            for g in groups {
                let inner = unwrap(g)
                out += plans(in: inner, name: cleanName(g.lastPathComponent), notes: &notes)
            }
            let rest = children.filter { c in !groups.contains(c) }
            var restExtensions: [Part] = []
            for c in rest {
                let swift = swiftFiles(in: c)
                let kind = classify(c, swift: swift)
                if kind == .app {
                    out.append(Plan(root: c, parts: [Part(folder: c, name: appName(c, fallback: name), kind: .app, swiftCount: swift.count)], notes: []))
                } else if kind == .shared {
                    notes.append("\"\(c.lastPathComponent)\" (shared code) is not inside an app's folder; it was left out.")
                } else {
                    restExtensions.append(Part(folder: c, name: cleanName(c.lastPathComponent), kind: kind, swiftCount: swift.count))
                }
            }
            /* 1.4.1: an extension that came on its own goes to the app it belongs to */
            for ext in restExtensions {
                let scored = out.indices.compactMap { i -> (Int, Int)? in
                    guard let app = out[i].parts.first(where: { $0.kind == .app }),
                          !out[i].parts.contains(where: { $0.kind == ext.kind }) else { return nil }
                    return (i, belongs(ext, to: app))
                }
                let candidates = scored.filter { $0.1 > 0 }
                guard let best = candidates.max(by: { $0.1 < $1.1 }) ?? (scored.count == 1 ? scored.first : nil) else {
                    notes.append("\"\(ext.folder.lastPathComponent)\" (\(ext.kind.rawValue.lowercased())): it is not clear which app it belongs to; it was left out.")
                    continue
                }
                var plan = out[best.0]
                var part = ext
                if let app = plan.parts.first(where: { $0.kind == .app }) { part.name = extensionName(ext.name, app: app.name) }
                plan.parts.append(part)
                plan.parts.sort { order($0.kind) < order($1.kind) }
                out[best.0] = plan
            }
            return out
        }

        let parts = childParts(root).filter { p in children.contains(p.folder) }
        let entries = parts.filter { $0.kind != .shared }
        let apps = entries.filter { $0.kind == .app }
        if loose || entries.count <= 1 || apps.isEmpty {
            /* one app: the whole folder (its subfolders are its own groups of code) */
            if !loose && apps.isEmpty && entries.count > 1 {
                notes.append("\(name): none of its folders has an @main App (or app delegate); it was left out.")
                return []
            }
            return [Plan(root: root, parts: [Part(folder: root, name: name, kind: .app, swiftCount: swiftFiles(in: root).count)], notes: [])]
        }

        /* one plan per app; each extension goes to the app its name starts with (the only app, else) */
        var byApp: [String: [Part]] = [:]
        var planNotes: [String: [String]] = [:]
        for app in apps { byApp[app.name] = [app] }
        func owner(_ part: Part) -> String? {
            let matches = apps.filter { part.name.hasPrefix($0.name) }
            if let best = matches.max(by: { $0.name.count < $1.name.count }) { return best.name }
            return apps.count == 1 ? apps[0].name : nil
        }
        for part in parts where part.kind.isExtension {
            guard let o = owner(part) else {
                notes.append("\"\(part.name)\" (\(part.kind.rawValue.lowercased())): no app has a name it starts with; it was left out.")
                continue
            }
            if byApp[o]!.contains(where: { $0.kind == part.kind }) {
                planNotes[o, default: []].append("\"\(part.name)\": only one \(part.kind.rawValue.lowercased()) extension per app is imported; this one was left out.")
                continue
            }
            byApp[o]!.append(part)
        }
        for part in parts where part.kind == .shared {
            if let o = apps.filter({ part.name.hasPrefix($0.name) }).max(by: { $0.name.count < $1.name.count })?.name {
                byApp[o]!.append(part)
            } else {
                /* code no app's name claims: into every app */
                for app in apps { byApp[app.name]!.append(part) }
                if apps.count > 1 { notes.append("\"\(part.name)\" (shared code) went into every app.") }
            }
        }
        return apps.map { app in
            var ps = byApp[app.name]!.sorted { order($0.kind) < order($1.kind) }
            /* 1.4.1: generic names: the app takes the zip's / folder's, an extension <app><name> */
            let appNew = isGeneric(app.name) ? (apps.count == 1 ? name : name + app.name) : app.name
            for i in ps.indices {
                switch ps[i].kind {
                case .app: ps[i].name = appNew
                case .shared: break
                default: ps[i].name = extensionName(ps[i].name, app: appNew)
                }
            }
            return Plan(root: root, parts: ps, notes: planNotes[app.name] ?? [])
        }
    }

    /// 1.4.1: folder names that say nothing about the app
    private static let genericNames: Set<String> = ["app", "application", "main", "source", "sources", "src", "ios", "code",
                                                    "project", "target", "extension", "extensions", "widget", "widgets",
                                                    "share", "shareextension", "broadcast", "broadcastupload", "upload", "emitter"]
    private static func isGeneric(_ name: String) -> Bool {
        genericNames.contains(name.lowercased().replacingOccurrences(of: " ", with: ""))
    }

    /// 1.4.1: an app folder's name, or the zip's / folder's it came in when its own is generic
    private static func appName(_ folder: URL, fallback: String) -> String {
        let own = cleanName(folder.lastPathComponent)
        return isGeneric(own) ? fallback : own
    }

    /// 1.4.1: an extension called "Extension" or "Widget" becomes <app><name>
    private static func extensionName(_ name: String, app: String) -> String {
        isGeneric(name) && !name.hasPrefix(app) ? app + name : name
    }

    /// 1.4.1: how surely an extension that came on its own belongs to an app (0: no sign)
    private static func belongs(_ ext: Part, to app: Part) -> Int {
        var score = 0
        if ext.name.hasPrefix(app.name) { score += 100 }
        func displayName(_ folder: URL) -> String? {
            for plist in files(in: folder) where plist.pathExtension == "plist" {
                if let n = readPlist(plist)["CFBundleDisplayName"] as? String, !n.contains("$(") {
                    return n.lowercased().replacingOccurrences(of: " ", with: "")
                }
            }
            return nil
        }
        if let a = displayName(app.folder), let e = displayName(ext.folder), a == e { score += 50 }
        /* the app's App Groups, named in the extension's code or entitlements */
        var groups: [String] = []
        for file in files(in: app.folder) where file.pathExtension == "entitlements" || file.lastPathComponent == "AppEntitlements.plist" {
            groups += readPlist(file)["com.apple.security.application-groups"] as? [String] ?? []
        }
        if !groups.isEmpty {
            var text = ""
            for file in files(in: ext.folder) where ["swift", "plist", "entitlements"].contains(file.pathExtension) {
                text += (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            }
            if groups.contains(where: { text.contains($0) }) { score += 40 }
        }
        /* the same Swift files (a protocol both sides use) */
        let common: Set<String> = ["ContentView.swift", "Info.swift", "Utils.swift", "Extensions.swift", "Constants.swift", "Models.swift"]
        let appFiles = Set(swiftFiles(in: app.folder).map { $0.lastPathComponent }).subtracting(common)
        let extFiles = Set(swiftFiles(in: ext.folder).map { $0.lastPathComponent }).subtracting(common)
        score += 10 * appFiles.intersection(extFiles).count
        return score
    }

    /// 1.2: "EZStats_v2.18.2" → "EZStats": no version, copy number or branch at the end of the name
    static func cleanName(_ raw: String) -> String {
        let patterns = [
            #"\s*\(\d+\)$"#,                                   // " (1)": a copy
            #"[\s_\-.]+([Mm]ain|[Mm]aster)$"#,                          // GitHub's zip
            #"[\s_\-.]+[vV]\d+(?:[._]\d+)*$"#,                  // "_v2.18.2", " v3", "-V1_2"
            #"(?<=[a-z])V\d+(?:[._]\d+)*$"#,                     // "FocusPocusV3" (not "Rev2")
            #"[\s_\-]+\d+(?:[._]\d+)+$"#,                       // "-1.0", " 2.18.2"
            #"[\s_\-]+\d+$"#                                    // "_2"
        ]
        var name = raw.trimmingCharacters(in: .whitespaces)
        var changed = true
        while changed {
            changed = false
            for p in patterns {
                guard let re = try? NSRegularExpression(pattern: p) else { continue }
                let range = NSRange(name.startIndex..., in: name)
                let out = re.stringByReplacingMatches(in: name, range: range, withTemplate: "")
                if out != name, !out.trimmingCharacters(in: .whitespaces).isEmpty {
                    name = out.trimmingCharacters(in: .whitespaces)
                    changed = true
                }
            }
        }
        return name
    }

    private static func order(_ k: Kind) -> Int {
        switch k { case .app: return 0; case .widget: return 1; case .share: return 2; case .broadcast: return 3; case .safari: return 4; case .shared: return 5 }
    }

    /// App, widget, Share extension, or code they share
    private static func classify(_ folder: URL, swift: [URL]) -> Kind {
        /* its Info.plist says it */
        for plist in files(in: folder) where plist.pathExtension == "plist" {
            if let point = (readPlist(plist)["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String {
                if point.contains("broadcast-services-upload") { return .broadcast }
                if point.contains("Safari.web-extension") { return .safari }
                if point.contains("widgetkit") { return .widget }
                if point.contains("share-services") { return .share }
            }
        }
        var text = ""
        for url in swift.prefix(200) {
            if let t = try? String(contentsOf: url, encoding: .utf8) { text += t + "\n" }
        }
        /* 1.8.1: an @main App (or app delegate) wins over words found in its code: an app that writes the code
           of an extension in a string (an exporter) was taken for that extension ("No app was found") */
        if text.range(of: #"@main\s+(?:public\s+|final\s+)*(?:struct|class)\s+\w+\s*:\s*(?:App\b|UIResponder\s*,\s*UIApplicationDelegate)"#, options: .regularExpression) != nil {
            return .app
        }
        /* 1.4: ReplayKit's sample handler: a Broadcast Upload extension */
        if text.contains("import ReplayKit") && text.contains("RPBroadcastSampleHandler") {
            return .broadcast
        }
        if text.contains("WidgetBundle") || text.contains("WidgetConfiguration") || text.contains("ActivityConfiguration(") {
            return .widget
        }
        /* 1.8: a Safari web extension's native handler */
        if text.contains("SFExtensionMessageKey") || text.contains("SFSafariExtensionHandler") {
            return .safari
        }
        if text.contains("SLComposeServiceViewController") || text.contains("extensionContext") {
            return .share
        }
        if text.contains("@main") || text.contains("UIApplicationMain") {
            if text.contains(": App") || text.contains("UIApplicationDelegate") || text.contains("UIApplicationMain") { return .app }
        }
        /* the folder's name, last */
        let name = folder.lastPathComponent.lowercased()
        if name.contains("widget") { return .widget }
        if name.contains("share") || name.contains("compartir") { return .share }
        return .shared
    }

    static func summary(_ batch: Batch) -> String {
        var lines: [String] = []
        let several = batch.plans.count > 1
        var projects = 0
        for plan in batch.plans {
            if several, let app = plan.parts.first(where: { $0.kind == .app }) {
                lines.append("▸ \(app.name)")
            }
            for p in plan.parts {
                let what: String
                switch p.kind {
                case .app: what = "App"
                case .widget: what = "Widget extension"
                case .share: what = "Share extension"
                case .broadcast: what = "Broadcast Upload extension (ReplayKit)"
                case .safari: what = "Safari web extension"
                case .shared: what = "Shared code (copied into each project)"
                }
                lines.append("• \(what): \(p.name) — \(p.swiftCount) Swift file\(p.swiftCount == 1 ? "" : "s")")
            }
            lines.append(contentsOf: plan.notes)
            if several { lines.append("") }
            projects += plan.parts.filter { $0.kind != .shared }.count
        }
        if !several { lines.append("") }
        let apps = batch.plans.count
        lines.append(projects == 1 ? "1 project will be created, with its Config and Resources folders."
                     : "\(projects) projects will be created\(apps > 1 ? " (\(apps) apps)" : ""), each with its Config and Resources folders; the extensions are turned on in their app's Export › Extensions.")
        lines.append(contentsOf: batch.notes)
        return lines.joined(separator: "\n")
    }

    // MARK: making the projects

    /// The executable each project gets (the same names run() uses)
    private static func executables(_ plan: Plan) -> [(part: Part, exe: String)] {
        guard let appPart = plan.parts.first(where: { $0.kind == .app }) else { return [] }
        let appExe = identifier(appPart.name, fallback: "ImportedApp")
        var out: [(part: Part, exe: String)] = [(part: appPart, exe: appExe)]
        for part in plan.parts where part.kind.isExtension {
            let kindSuffix = part.kind.suffix
            var exe = identifier(part.name, fallback: appExe + kindSuffix)
            if exe == appExe { exe += kindSuffix }
            out.append((part: part, exe: exe))
        }
        return out
    }

    /// 1.1: a project already there with that executable or name
    private static func existingProject(executable: String, name: String) -> NXProject? {
        let projectsURL = NXBootstrap.shared().rootURL.appendingPathComponent("Projects")
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: projectsURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return nil }
        for url in items where fm.fileExists(atPath: url.appendingPathComponent("Config/Project.plist").path) {
            guard let p = NXProject(url: url) else { continue }
            let exe = p.projectConfig.executable ?? ""
            let display = p.projectConfig.displayName ?? ""
            if exe == executable || display == name || display == executable { return p }
        }
        return nil
    }

    /// 1.1: the projects of this zip that already exist (by part name)
    static func conflicts(_ batch: Batch) -> [(name: String, project: NXProject)] {
        batch.plans.flatMap { plan in
            executables(plan).compactMap { item in
                existingProject(executable: item.exe, name: item.part.name).map { (name: item.part.name, project: $0) }
            }
        }
    }

    static func run(_ plan: Plan, replace: Bool = false) throws -> (projects: [NXProject], notes: [String]) {
        let projectsURL = NXBootstrap.shared().rootURL.appendingPathComponent("Projects")
        var org = ProjectTemplateOptionsModel(schemeKind: .app).normalizedOrganizationIdentifier
        if org.isEmpty { org = "com.example" }
        let shared = plan.parts.filter { $0.kind == .shared }
        var created: [NXProject] = []
        var replaced: [NXProject] = []
        var notes: [String] = plan.notes
        do {
            guard let appPart = plan.parts.first(where: { $0.kind == .app }) else { throw ImportError.noApp }
            let appExe = identifier(appPart.name, fallback: "ImportedApp")
            let appBundle = "\(org).\(appExe)"
            let appExisting = replace ? existingProject(executable: appExe, name: appPart.name) : nil
            let app = try make(appPart, executable: appExe, bundle: appBundle, org: org, shared: shared, into: projectsURL,
                               existing: appExisting, notes: &notes)
            if appExisting == nil { created.append(app) } else { replaced.append(app) }
            for part in plan.parts where part.kind.isExtension {
                let kindSuffix = part.kind.suffix
                var exe = identifier(part.name, fallback: appExe + kindSuffix)
                if exe == appExe { exe += kindSuffix }
                let extExisting = replace ? existingProject(executable: exe, name: part.name) : nil
                let ext = try make(part, executable: exe, bundle: "\(appBundle).\(exe)", org: appBundle, shared: shared, into: projectsURL,
                                   existing: extExisting, notes: &notes)
                if extExisting == nil { created.append(ext) } else { replaced.append(ext) }
                ForkEmbeddedExtensions.setEmbedded(ext, in: app, on: true)
            }
            ForkPreflight.ensureEncryptionExempt(app)
        } catch {
            for p in created { try? FileManager.default.removeItem(at: p.url as URL) }
            throw error
        }
        return (replaced + created, notes)
    }

    static func discard(_ batch: Batch) {
        try? FileManager.default.removeItem(at: batch.temp)
    }

    /// 1.2.1: the folders every Swift file of `folder` is inside ("EZStats" for EZStats/App.swift, EZStats/Views/A.swift)
    private static func wrapperPath(of folder: URL) -> String {
        let dirs: [[String]] = swiftFiles(in: folder).map { url in
            Array(relative(url, to: folder).split(separator: "/").dropLast().map(String.init))
        }
        guard var common = dirs.first else { return "" }
        for d in dirs.dropFirst() {
            var n = 0
            while n < common.count && n < d.count && common[n] == d[n] { n += 1 }
            common = Array(common.prefix(n))
            if common.isEmpty { break }
        }
        return common.joined(separator: "/")
    }

    private static func identifier(_ name: String, fallback: String) -> String {
        var r = String(name.unicodeScalars.filter { (CharacterSet.alphanumerics.contains($0) && $0.isASCII) || $0 == "_" })
        if r.isEmpty { r = fallback }
        if let f = r.unicodeScalars.first, CharacterSet.decimalDigits.contains(f) { r = "App" + r }
        return r
    }

    private static func make(_ part: Part, executable: String, bundle: String, org: String, shared: [Part],
                             into projectsURL: URL, existing: NXProject? = nil, notes: inout [String]) throws -> NXProject {
        let fm = FileManager.default
        guard let project = existing ?? NXProject.createProject(at: projectsURL, withName: executable, withOrganizationIdentifier: org,
                                                    withBundleIdentifier: bundle, withSchemeKind: .app,
                                                    withLanguageKind: .swift, withInterfaceKind: .swiftUI) else {
            throw ImportError.creationFailed(part.name)
        }
        let replacing = existing != nil
        let root = project.url as URL
        /* the template's Swift files (or the old version's) would clash with the imported @main */
        for file in ProjectFileIndex.files(in: root) where file.pathExtension == "swift" {
            try? fm.removeItem(at: file)
        }

        var info: [String: Any] = [:]
        var entitlements: [String: Any] = [:]
        var resources = 0
        var catalogs: [URL] = []
        /* 1.7: C, C++ and Objective-C */
        var native: [String] = []
        var zipConfig: [String: Any] = [:]
        if replacing {
            let zipFolders: [URL] = [part.folder] + shared.map { $0.folder }
            let bringsNative = zipFolders.contains { folder in
                files(in: folder).contains { nativeSources.contains($0.pathExtension) && !relative($0, to: folder).hasPrefix("Resources/") }
            }
            if bringsNative {
                let resourcesPath = project.resourcesURL.standardizedFileURL.path + "/"
                for file in files(in: root) where nativeSources.contains(file.pathExtension) || nativeHeaders.contains(file.pathExtension) {
                    if file.standardizedFileURL.path.hasPrefix(resourcesPath) { continue }
                    try? fm.removeItem(at: file)
                }
            }
        }

        func take(_ folder: URL, prefix: String) throws {
            /* the shared code's folder stays apart: Shared/<name>/… */
            let excludeNested = part.kind == .app && part.folder == folder ? shared.map { $0.folder.standardizedFileURL.path } : []
            /* 1.2.1: the folder all its Swift files are in is not kept in the paths (they go to the root) */
            let wrapper = wrapperPath(of: folder)
            for file in files(in: folder) {
                if excludeNested.contains(where: { file.standardizedFileURL.path.hasPrefix($0 + "/") }) { continue }
                var raw = relative(file, to: folder)
                if !wrapper.isEmpty, raw.hasPrefix(wrapper + "/") { raw = String(raw.dropFirst(wrapper.count + 1)) }
                let name = file.lastPathComponent
                /* 1.2.1: a zipped Nyxian project: its Config is the new project's own */
                if raw.hasPrefix("Config/") {
                    if name == "AppEntitlements.plist" { entitlements.merge(readPlist(file)) { a, _ in a } }
                    if raw == "Config/Project.plist" && zipConfig.isEmpty { zipConfig = readPlist(file) }
                    continue
                }
                let rel = prefix + raw
                /* 1.7: C, C++ and Objective-C go to the root, where the build looks for them */
                if nativeSources.contains(file.pathExtension) || nativeHeaders.contains(file.pathExtension),
                   !raw.hasPrefix("Resources/") {
                    try copy(file, to: root.appendingPathComponent(rel))
                    if nativeSources.contains(file.pathExtension) { native.append(rel) }
                    /* the copy an earlier import left in Resources */
                    removeStaleResource(rel, in: project.resourcesURL)
                    continue
                }
                switch file.pathExtension {
                case "swift":
                    try copy(file, to: root.appendingPathComponent(rel))
                case "xcassets":
                    catalogs.append(file)
                case "entitlements":
                    entitlements.merge(readPlist(file)) { a, _ in a }
                case "plist" where name == "Info.plist" || name == "Info-extra.plist" || name.hasSuffix("-Info.plist"):
                    info.merge(readPlist(file)) { a, _ in a }
                case "storyboard" where name.lowercased().contains("launch"):
                    break   /* Nyxian makes the launch screen */
                default:
                    if name == "Package.swift" || name == "Package.resolved" || name == ".DS_Store" { continue }
                    var r = rel
                    if r.hasPrefix(prefix + "Resources/") { r = prefix + String(r.dropFirst((prefix + "Resources/").count)) }
                    if r.hasPrefix("Resources/") { r = String(r.dropFirst("Resources/".count)) }
                    try copy(file, to: project.resourcesURL.appendingPathComponent(r))
                    resources += 1
                }
            }
        }
        try take(part.folder, prefix: "")
        for s in shared { try take(s.folder, prefix: "Shared/\(s.name)/") }

        if !native.isEmpty {
            useNativeFlags(of: zipConfig, sources: native, in: project)
            notes.append("\(part.name): \(native.count) C / C++ / Objective-C file\(native.count == 1 ? "" : "s") to compile.")
        }

        /* images of the asset catalogs as loose files; the app's icon */
        var iconDone = false
        for catalog in catalogs {
            if part.kind == .app, !replacing, !iconDone, let set = SwiftPlaygroundsImporter.appIconSet(in: catalog),
               let image = SwiftPlaygroundsImporter.largestImage(in: set) {
                iconDone = (try? ForkAppIcon.install(image, in: project)) != nil
            }
            let converted = SwiftPlaygroundsImporter.convertAssetCatalogImages(catalog, into: project.resourcesURL)
            resources += converted.images
            if converted.skipped > 0 {
                notes.append("\(part.name): \(converted.skipped) color / symbol asset(s) of \(catalog.lastPathComponent) were not converted (asset catalogs cannot be compiled on the device).")
            }
        }

        /* Info.plist → Info-extra.plist, without what Nyxian writes itself and Xcode's $(VARIABLES) */
        /* 1.4: an extension is named after its folder (its CFBundleDisplayName is often the app's) */
        let display = part.kind == .app ? ((info["CFBundleDisplayName"] as? String).flatMap { $0.contains("$(") ? nil : $0 } ?? part.name) : part.name
        let version = (info["CFBundleShortVersionString"] as? String).flatMap { $0.contains("$(") ? nil : $0 }
        let build = (info["CFBundleVersion"] as? String).flatMap { $0.contains("$(") ? nil : $0 }
        var extra = clean(info, executable: executable) as? [String: Any] ?? [:]
        for key in ["CFBundleExecutable", "CFBundleIdentifier", "CFBundleName", "CFBundleDisplayName", "CFBundleVersion",
                    "CFBundleShortVersionString", "CFBundlePackageType", "CFBundleDevelopmentRegion",
                    "CFBundleInfoDictionaryVersion", "MinimumOSVersion", "LSRequiresIPhoneOS",
                    "UILaunchStoryboardName", "UIMainStoryboardFile", "UIApplicationSceneManifest"] {
            extra.removeValue(forKey: key)
        }
        switch part.kind {
        case .app:
            extra.removeValue(forKey: "NSExtension")
        case .widget:
            /* 1.4: a point it wrote itself stays */
            var ns = extra["NSExtension"] as? [String: Any] ?? [:]
            if ns["NSExtensionPointIdentifier"] == nil { ns["NSExtensionPointIdentifier"] = "com.apple.widgetkit-extension" }
            extra["NSExtension"] = ns
        case .broadcast:
            extra["NSExtension"] = broadcastExtension(extra["NSExtension"] as? [String: Any] ?? [:], part: part)
        case .safari:
            /* 1.8: its own NSExtension stays; the point and the usual principal class if it says nothing */
            var ns = extra["NSExtension"] as? [String: Any] ?? [:]
            if ns["NSExtensionPointIdentifier"] == nil { ns["NSExtensionPointIdentifier"] = "com.apple.Safari.web-extension" }
            if ns["NSExtensionPrincipalClass"] == nil { ns["NSExtensionPrincipalClass"] = "\(executable).SafariWebExtensionHandler" }
            extra["NSExtension"] = ns
        case .share:
            extra["NSExtension"] = shareExtension(extra["NSExtension"] as? [String: Any] ?? [:], part: part,
                                                  executable: executable, notes: &notes)
        case .shared:
            break
        }
        /* 1.1: replacing: the keys it had stay, the zip's are updated */
        if replacing {
            let old = readPlist(root.appendingPathComponent("Info-extra.plist"))
            extra = old.merging(extra) { _, new in new }
        }
        if !extra.isEmpty {
            let data = try PropertyListSerialization.data(fromPropertyList: extra, format: .xml, options: 0)
            try data.write(to: root.appendingPathComponent("Info-extra.plist"), options: .atomic)
        }
        /* the entitlements it asks for (App Groups reach the app's Info.plist and its extensions) */
        var cleanEntitlements = clean(entitlements, executable: executable) as? [String: Any] ?? [:]
        /* 1.3.2: Replace keeps the entitlements the project already had (Increased Memory Limit,
           Extended Virtual Addressing… turned on in Export); the zip's are added on top */
        if replacing {
            let old = readPlist(root.appendingPathComponent("Config/AppEntitlements.plist"))
            cleanEntitlements = old.merging(cleanEntitlements) { _, new in new }
        }
        if !cleanEntitlements.isEmpty {
            let data = try PropertyListSerialization.data(fromPropertyList: cleanEntitlements, format: .xml, options: 0)
            try data.write(to: root.appendingPathComponent("Config/AppEntitlements.plist"), options: .atomic)
        }
        /* 1.1: a replaced project keeps its name */
        SwiftPlaygroundsImporter.updateProjectConfig(project, displayName: replacing ? (project.projectConfig.displayName ?? display) : display,
                                                     displayVersion: version, bundleVersion: build)
        _ = project.reload()
        return project
    }

    /// 1.4: a Broadcast Upload extension's NSExtension: the template, with the folder's own merged over it (it wins)
    private static func broadcastExtension(_ given: [String: Any], part: Part) -> [String: Any] {
        var own = given
        /* an RPBroadcastProcessMode next to the point belongs in NSExtensionAttributes */
        if let mode = own["RPBroadcastProcessMode"] {
            var attributes = own["NSExtensionAttributes"] as? [String: Any] ?? [:]
            if attributes["RPBroadcastProcessMode"] == nil { attributes["RPBroadcastProcessMode"] = mode }
            own["NSExtensionAttributes"] = attributes
            own.removeValue(forKey: "RPBroadcastProcessMode")
        }
        var principal = "SampleHandler"
        for url in swiftFiles(in: part.folder) {
            guard let text = try? String(contentsOf: url, encoding: .utf8), text.contains("RPBroadcastSampleHandler") else { continue }
            if let name = capture(text, #"@objc\((\w+)\)\s*(?:(?:public|open|final|internal)\s+)*class\s+\w+\s*:\s*RPBroadcastSampleHandler"#) {
                principal = name
            } else if let cls = capture(text, #"class\s+(\w+)\s*:\s*RPBroadcastSampleHandler"#) {
                principal = "\(identifier(part.name, fallback: "Broadcast")).\(cls)"
            }
            break
        }
        let template: [String: Any] = [
            "NSExtensionPointIdentifier": "com.apple.broadcast-services-upload",
            "NSExtensionPrincipalClass": principal,
            "NSExtensionAttributes": ["RPBroadcastProcessMode": "RPBroadcastProcessModeSampleBuffer"]
        ]
        return ForkEmbeddedExtensions.deepMerge(template, own)
    }

    /// A Share extension's NSExtension: its point, a principal class (storyboards cannot be compiled here) and an activation rule
    private static func shareExtension(_ given: [String: Any], part: Part, executable: String, notes: inout [String]) -> [String: Any] {
        var ns = given
        ns["NSExtensionPointIdentifier"] = "com.apple.share-services"
        if ns["NSExtensionPrincipalClass"] == nil, let cls = principalClass(in: part.folder) {
            ns["NSExtensionPrincipalClass"] = "\(executable).\(cls)"
        }
        if ns["NSExtensionMainStoryboard"] != nil {
            if ns["NSExtensionPrincipalClass"] != nil {
                ns.removeValue(forKey: "NSExtensionMainStoryboard")
                notes.append("\(part.name): its storyboard was replaced by the view controller class (storyboards cannot be compiled on the device).")
            } else {
                notes.append("\(part.name): it starts from a storyboard, which cannot be compiled on the device; give it a view controller class (NSExtensionPrincipalClass).")
            }
        }
        if ns["NSExtensionPrincipalClass"] == nil && ns["NSExtensionMainStoryboard"] == nil {
            notes.append("\(part.name): no view controller class was found for the Share extension; set NSExtensionPrincipalClass in its Info-extra.plist.")
        }
        var attributes = ns["NSExtensionAttributes"] as? [String: Any] ?? [:]
        if attributes["NSExtensionActivationRule"] == nil {
            attributes["NSExtensionActivationRule"] = [
                "NSExtensionActivationSupportsText": true,
                "NSExtensionActivationSupportsWebURLWithMaxCount": 1,
                "NSExtensionActivationSupportsImageWithMaxCount": 10,
                "NSExtensionActivationSupportsFileWithMaxCount": 10
            ] as [String: Any]
        }
        ns["NSExtensionAttributes"] = attributes
        return ns
    }

    /// The class the Share sheet opens: an SLComposeServiceViewController, else a UIViewController
    private static func principalClass(in folder: URL) -> String? {
        var fallback: String?
        for url in swiftFiles(in: folder) {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            if let c = capture(text, #"class\s+(\w+)\s*:\s*SLComposeServiceViewController"#) { return c }
            if fallback == nil, let c = capture(text, #"class\s+(\w+)\s*:\s*UIViewController"#) { fallback = c }
        }
        return fallback
    }

    private static func capture(_ text: String, _ pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let r = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }

    /// $(PRODUCT_MODULE_NAME) and the like become the executable; other $(…) values are left out
    private static func clean(_ value: Any, executable: String) -> Any? {
        switch value {
        case let s as String:
            var t = s
            for v in ["$(PRODUCT_MODULE_NAME)", "$(PRODUCT_NAME)", "$(EXECUTABLE_NAME)", "$(TARGET_NAME)",
                      "${PRODUCT_MODULE_NAME}", "${PRODUCT_NAME}", "${EXECUTABLE_NAME}", "${TARGET_NAME}"] {
                t = t.replacingOccurrences(of: v, with: executable)
            }
            return (t.contains("$(") || t.contains("${")) ? nil : t
        case let d as [String: Any]:
            var out: [String: Any] = [:]
            for (k, v) in d { if let c = clean(v, executable: executable) { out[k] = c } }
            return out
        case let a as [Any]:
            return a.compactMap { clean($0, executable: executable) }
        default:
            return value
        }
    }

    /// 1.7: the clang and linker flags the zip's own project had, for its C, C++ or Objective-C code
    private static func useNativeFlags(of zipConfig: [String: Any], sources: [String], in project: NXProject) {
        let root = project.url as URL
        let plistURL = root.appendingPathComponent("Config/Project.plist")
        var plist = readPlist(plistURL)
        guard !plist.isEmpty else { return }
        if let flags = zipConfig["NXClangFlags"] as? [String], !flags.isEmpty { plist["NXClangFlags"] = flags }
        if let flags = zipConfig["NXLinkerFlags"] as? [String], !flags.isEmpty { plist["NXLinkerFlags"] = flags }
        if let auto = zipConfig["NXLinkFrameworksAutomatically"] as? Bool { plist["NXLinkFrameworksAutomatically"] = auto }
        let clangFlags = plist["NXClangFlags"] as? [String] ?? []
        var linkerFlags = plist["NXLinkerFlags"] as? [String] ?? []
        let hasCXX = sources.contains { $0.hasSuffix(".cpp") || $0.hasSuffix(".mm") }
        if hasCXX && !clangFlags.contains("-lc++") && !linkerFlags.contains("-lc++") {
            linkerFlags.append("-lc++")
            plist["NXLinkerFlags"] = linkerFlags
        }
        if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
            try? data.write(to: plistURL, options: .atomic)
        }
    }

    /// 1.7: removes a file of Resources, and the folders it leaves empty
    private static func removeStaleResource(_ relativePath: String, in resources: URL) {
        let fm = FileManager.default
        let file = resources.appendingPathComponent(relativePath)
        guard fm.fileExists(atPath: file.path) else { return }
        try? fm.removeItem(at: file)
        let top = resources.standardizedFileURL.path
        var folder = file.deletingLastPathComponent().standardizedFileURL
        while folder.path.hasPrefix(top + "/") {
            guard let left = try? fm.contentsOfDirectory(atPath: folder.path), left.isEmpty else { break }
            try? fm.removeItem(at: folder)
            folder = folder.deletingLastPathComponent().standardizedFileURL
        }
    }

    private static func readPlist(_ url: URL) -> [String: Any] {
        guard let data = try? Data(contentsOf: url),
              let d = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] else { return [:] }
        return d
    }

    private static func copy(_ source: URL, to destination: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: destination.path) { try fm.removeItem(at: destination) }
        try fm.copyItem(at: source, to: destination)
    }
}

// MARK: - Projects: the button and the picker

extension ContentViewController {
    /* 1.5.0: the picker opens in the folder of the last zip; the zip is copied here, the original stays */
    func forkPresentAppZipPicker() {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.zip], asCopy: false)
        if let last = ForkAppZipInbox.lastFolder { picker.directoryURL = last }
        ForkAppZipInbox.pick(picker) { [weak self] url in
            ForkAppZipInbox.lastFolder = url.deletingLastPathComponent()
            self?.forkImportCopy(of: url)
        }
        picker.modalPresentationStyle = .formSheet
        present(picker, animated: true)
    }

    /// 1.5.0: the button's menu: the newest zip of your zips folder in one tap, or the picker
    func forkAppZipMenu() -> UIMenu {
        let dynamic = UIDeferredMenuElement.uncached { [weak self] completion in
            var items: [UIMenuElement] = []
            if let zip = ForkAppZipInbox.newestZip() {
                let age = RelativeDateTimeFormatter().localizedString(for: zip.date, relativeTo: Date())
                items.append(UIAction(title: "Importar \(zip.url.lastPathComponent)", subtitle: age, image: UIImage(systemName: "bolt.fill")) { _ in
                    self?.forkImportFromInbox(zip.url)
                })
            } else if let folder = ForkAppZipInbox.folder {
                items.append(UIAction(title: "No zips in \(folder.lastPathComponent)", attributes: .disabled) { _ in })
            }
            items.append(UIAction(title: "Choose Zip…", image: UIImage(systemName: "doc.zipper")) { _ in self?.forkPresentAppZipPicker() })
            let folderTitle = ForkAppZipInbox.folder.map { "Zips Folder: \($0.lastPathComponent)…" } ?? "Choose Zips Folder…"
            items.append(UIMenu(options: .displayInline, children: [
                UIAction(title: folderTitle, image: UIImage(systemName: "folder.badge.gearshape")) { _ in
                    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder], asCopy: false)
                    ForkAppZipInbox.pick(picker) { url in
                        ForkAppZipInbox.setFolder(url)
                        NXAlertDiagnosticPresenter.notifyUser(with: .note, withMessage: "Zips folder: \(url.lastPathComponent). The import button now offers its newest zip (subfolders too).", withDelay: 0.0)
                    }
                    self?.present(picker, animated: true)
                }
            ]))
            completion(items)
        }
        return UIMenu(title: "Import App from Zip", children: [dynamic])
    }

    private func forkImportFromInbox(_ url: URL) {
        guard let folder = ForkAppZipInbox.folder else { return }
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        forkImportCopy(of: url)
    }

    /// Copies a zip somewhere of ours (the original is never touched) and imports the copy
    private func forkImportCopy(of url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("fork-appzip-\(UUID().uuidString)-\(url.lastPathComponent)")
        var failure: Error?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: nil) { readable in
            do { try FileManager.default.copyItem(at: readable, to: copy) } catch { failure = error }
        }
        guard failure == nil, FileManager.default.fileExists(atPath: copy.path) else {
            NXAlertDiagnosticPresenter.notifyUser(with: .error, withMessage: "Could not read \(url.lastPathComponent): \(failure?.localizedDescription ?? "not downloaded yet").", withDelay: 0.0)
            return
        }
        forkImportAppZip(copy)
        try? FileManager.default.removeItem(at: copy)
    }

    func forkImportAppZip(_ url: URL) {
        let batch: ForkAppZipImport.Batch
        do {
            batch = try ForkAppZipImport.analyze(zip: url)
        } catch {
            NXAlertDiagnosticPresenter.notifyUser(with: .error, withMessage: error.localizedDescription, withDelay: 0.0)
            return
        }
        /* 1.6.0: projects that already exist: replaced right away, no questions (only the result with Subir a Connect) */
        if !ForkAppZipImport.conflicts(batch).isEmpty {
            forkRunAppZipImport(batch, replace: true)
            return
        }
        let alert = UIAlertController(title: "Import App from Zip", message: ForkAppZipImport.summary(batch), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in ForkAppZipImport.discard(batch) })
        alert.addAction(UIAlertAction(title: "Import", style: .default) { [weak self] _ in
            guard let self else { return }
            /* 1.1: projects with the same name: replace them, keep both, or stop */
            let conflicts = ForkAppZipImport.conflicts(batch)
            guard !conflicts.isEmpty else { self.forkRunAppZipImport(batch, replace: false); return }
            let names = conflicts.map { "• \($0.name)" }.joined(separator: "\n")
            let ask = UIAlertController(title: conflicts.count == 1 ? "A project with this name exists" : "Projects with these names exist",
                                        message: names + "\n\nReplace updates them with the zip's files (their Swift files are replaced; Config, bundle ID, name, icon and extensions stay). Keep Both creates new ones.",
                                        preferredStyle: .alert)
            ask.addAction(UIAlertAction(title: "Replace", style: .destructive) { _ in self.forkRunAppZipImport(batch, replace: true) })
            ask.addAction(UIAlertAction(title: "Keep Both", style: .default) { _ in self.forkRunAppZipImport(batch, replace: false) })
            ask.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in ForkAppZipImport.discard(batch) })
            DispatchQueue.main.async { self.present(ask, animated: true) }
        })
        present(alert, animated: true)
    }

    /// 1.3: every app of the zip; one that fails does not stop the others
    private func forkRunAppZipImport(_ batch: ForkAppZipImport.Batch, replace: Bool) {
        var done: [NXProject] = []
        var notes: [String] = batch.notes
        var failures: [String] = []
        for plan in batch.plans {
            let appName = plan.parts.first(where: { $0.kind == .app })?.name ?? "app"
            do {
                let result = try ForkAppZipImport.run(plan, replace: replace)
                done += result.projects
                notes += result.notes
            } catch {
                failures.append("\(appName): \(error.localizedDescription)")
            }
        }
        ForkAppZipImport.discard(batch)
        ForkProjectIconLookup.clear()
        self.reloadProjectsFromDisk()
        let names = done.map { $0.projectConfig.displayName ?? $0.projectConfig.executable ?? "" }.joined(separator: ", ")
        var text = done.isEmpty ? "Nothing was imported." : (replace ? "Imported into: " : "Created: ") + "\(names)."
        if done.count > 1 { text += "\n\nThe extensions are on in their app's Export › Extensions." }
        if !failures.isEmpty { text += "\n\nNot imported:\n" + failures.joined(separator: "\n") }
        if !notes.isEmpty { text += "\n\n" + notes.joined(separator: "\n") }
        /* 1.5.0: the imported apps go to App Store Connect from here (Subir a Connect) */
        let apps = ForkXcodeOnMac.apps()
        let uploadable = done.compactMap { p in apps.first { ($0.url as URL).standardizedFileURL.path == (p.url as URL).standardizedFileURL.path } }
        let alert = UIAlertController(title: failures.isEmpty ? "Imported" : "Imported (with problems)", message: text, preferredStyle: .alert)
        for app in uploadable.prefix(4) {
            let name = app.projectConfig.displayName ?? (app.url as URL).lastPathComponent
            alert.addAction(UIAlertAction(title: uploadable.count == 1 ? "Subir a Connect" : "Subir \(name) a Connect", style: .default) { [weak self] _ in
                self?.forkUploadToConnect(app)
            })
        }
        /* 1.9.0: Export .ipa, the same window as hold a project › Export .ipa */
        for app in uploadable.prefix(4) {
            let name = app.projectConfig.displayName ?? (app.url as URL).lastPathComponent
            alert.addAction(UIAlertAction(title: uploadable.count == 1 ? "Export .ipa" : "Export .ipa: \(name)", style: .default) { [weak self] _ in
                guard let self else { return }
                ForkExportAssistant.present(from: self, project: app)
            })
        }
        alert.addAction(UIAlertAction(title: "OK", style: uploadable.isEmpty ? .default : .cancel))
        self.present(alert, animated: true)
    }

    /// 1.5.0: Preflight, then Xcode → App Store Connect for one app (also the projects list's hold menu)
    func forkUploadToConnect(_ project: NXProject) {
        let connect = ForkAppStoreConnectViewController(style: .insetGrouped)
        connect.uploadOnAppear = project
        let nav = UINavigationController(rootViewController: connect)
        nav.modalPresentationStyle = .formSheet
        present(nav, animated: true)
    }
}

/// 1.5.0: where your zips arrive (a folder you choose once, e.g. the one Claude's zips are saved in)
enum ForkAppZipInbox {
    private static let folderKey = "fork.appzip.folderBookmark"
    private static let lastKey = "fork.appzip.lastFolder"
    private static var delegates: [ObjectIdentifier: Delegate] = [:]

    final class Delegate: NSObject, UIDocumentPickerDelegate {
        let done: (URL) -> Void
        init(_ done: @escaping (URL) -> Void) { self.done = done }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            ForkAppZipInbox.delegates[ObjectIdentifier(controller)] = nil
            if let url = urls.first { done(url) }
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            ForkAppZipInbox.delegates[ObjectIdentifier(controller)] = nil
        }
    }

    /// Gives a picker its own delegate (kept until it closes)
    static func pick(_ picker: UIDocumentPickerViewController, done: @escaping (URL) -> Void) {
        let d = Delegate(done)
        delegates[ObjectIdentifier(picker)] = d
        picker.delegate = d
    }

    static var lastFolder: URL? {
        get { UserDefaults.standard.string(forKey: lastKey).map { URL(fileURLWithPath: $0, isDirectory: true) } }
        set { UserDefaults.standard.set(newValue?.path, forKey: lastKey) }
    }

    static func setFolder(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if let data = try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) { UserDefaults.standard.set(data, forKey: folderKey) }
    }

    static var folder: URL? {
        guard let data = UserDefaults.standard.data(forKey: folderKey) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale) else { return nil }
        if stale { setFolder(url) }
        return url
    }

    /// The newest .zip in the folder and its subfolders (3 levels)
    static func newestZip() -> (url: URL, date: Date)? {
        guard let root = folder else { return nil }
        let access = root.startAccessingSecurityScopedResource()
        defer { if access { root.stopAccessingSecurityScopedResource() } }
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isRegularFileKey]
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return nil }
        var best: (URL, Date)?
        var seen = 0
        for case let url as URL in e {
            seen += 1
            if seen > 5000 { break }
            if e.level > 3 { e.skipDescendants(); continue }
            guard url.pathExtension.lowercased() == "zip",
                  let v = try? url.resourceValues(forKeys: Set(keys)), v.isRegularFile == true else { continue }
            let date = v.contentModificationDate ?? .distantPast
            if best == nil || date > best!.1 { best = (url, date) }
        }
        return best.map { (url: $0.0, date: $0.1) }
    }
}
