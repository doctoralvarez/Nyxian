/*
 Fork doctoralvarez/Nyxian — version 1.2.1
 Changelog:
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
        case shared = "Shared code"
    }

    struct Part {
        let folder: URL
        let name: String
        var kind: Kind
        let swiftCount: Int
    }

    struct Plan {
        let temp: URL
        let root: URL
        /// one app (the whole zip) or an app plus extensions and shared code
        var parts: [Part]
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

    private static func visibleItems(_ url: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? [])
            .filter { !skipped($0) }
    }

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

    static func analyze(zip: URL) throws -> Plan {
        let fm = FileManager.default
        let temp = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppZip-\(UUID().uuidString)")
        try fm.createDirectory(at: temp, withIntermediateDirectories: true)
        guard unzipArchiveAtPath(zip.path, temp.path) else {
            try? fm.removeItem(at: temp)
            throw ImportError.unreadable
        }
        /* a folder that only wraps another one */
        var root = temp
        while true {
            let items = visibleItems(root)
            if items.count == 1, isDirectory(items[0]), items[0].pathExtension.isEmpty { root = items[0] } else { break }
        }
        guard !swiftFiles(in: root).isEmpty else {
            try? fm.removeItem(at: temp)
            throw ImportError.noSwift
        }
        var notes: [String] = []
        let rootName = cleanName(root == temp ? zip.deletingPathExtension().lastPathComponent : root.lastPathComponent)

        /* the folders with Swift code, and what each one is */
        let looseSwift = visibleItems(root).contains { $0.pathExtension == "swift" }
        var parts: [Part] = []
        for folder in visibleItems(root) where isDirectory(folder) && folder.pathExtension.isEmpty {
            let swift = swiftFiles(in: folder)
            guard !swift.isEmpty else { continue }
            parts.append(Part(folder: folder, name: cleanName(folder.lastPathComponent), kind: classify(folder, swift: swift), swiftCount: swift.count))
        }
        let entries = parts.filter { $0.kind != .shared }
        let apps = entries.filter { $0.kind == .app }
        if looseSwift || entries.count <= 1 || apps.isEmpty {
            /* one app: the whole zip (its folders are its own groups of code) */
            if !looseSwift && apps.isEmpty && entries.count > 1 {
                try? fm.removeItem(at: temp)
                throw ImportError.noApp
            }
            let count = swiftFiles(in: root).count
            return Plan(temp: temp, root: root, parts: [Part(folder: root, name: rootName, kind: .app, swiftCount: count)], notes: notes)
        }
        /* several apps: the main one is the one the others are named after, else the biggest */
        if apps.count > 1 {
            let main = apps.max { a, b in
                let ka = apps.filter { $0.name != a.name && $0.name.hasPrefix(a.name) }.count
                let kb = apps.filter { $0.name != b.name && $0.name.hasPrefix(b.name) }.count
                return ka != kb ? ka < kb : a.swiftCount < b.swiftCount
            }!
            for i in parts.indices where parts[i].kind == .app && parts[i].name != main.name {
                notes.append("\"\(parts[i].name)\" also looks like an app; it was left out (only one app per import).")
            }
            parts.removeAll { $0.kind == .app && $0.name != main.name }
        }
        /* one widget and one Share extension */
        for kind in [Kind.widget, .share] {
            let found = parts.filter { $0.kind == kind }
            if found.count > 1 {
                for extra in found.dropFirst() { notes.append("\"\(extra.name)\": only one \(kind.rawValue.lowercased()) extension is imported; this one was left out.") }
                var seen = false
                parts.removeAll { p in
                    guard p.kind == kind else { return false }
                    if !seen { seen = true; return false }
                    return true
                }
            }
        }
        parts.sort { order($0.kind) < order($1.kind) }
        return Plan(temp: temp, root: root, parts: parts, notes: notes)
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
        switch k { case .app: return 0; case .widget: return 1; case .share: return 2; case .shared: return 3 }
    }

    /// App, widget, Share extension, or code they share
    private static func classify(_ folder: URL, swift: [URL]) -> Kind {
        /* its Info.plist says it */
        for plist in files(in: folder) where plist.pathExtension == "plist" {
            if let point = (readPlist(plist)["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String {
                if point.contains("widgetkit") { return .widget }
                if point.contains("share-services") { return .share }
            }
        }
        var text = ""
        for url in swift.prefix(200) {
            if let t = try? String(contentsOf: url, encoding: .utf8) { text += t + "\n" }
        }
        if text.contains("WidgetBundle") || text.contains("WidgetConfiguration") || text.contains("ActivityConfiguration(") {
            return .widget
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

    static func summary(_ plan: Plan) -> String {
        var lines: [String] = []
        for p in plan.parts {
            let what: String
            switch p.kind {
            case .app: what = "App"
            case .widget: what = "Widget extension"
            case .share: what = "Share extension"
            case .shared: what = "Shared code (copied into each project)"
            }
            lines.append("• \(what): \(p.name) — \(p.swiftCount) Swift file\(p.swiftCount == 1 ? "" : "s")")
        }
        let projects = plan.parts.filter { $0.kind != .shared }.count
        lines.append("")
        lines.append(projects == 1 ? "1 project will be created, with its Config and Resources folders."
                                   : "\(projects) projects will be created, each with its Config and Resources folders; the extensions are turned on in the app's Export › Extensions.")
        lines.append(contentsOf: plan.notes)
        return lines.joined(separator: "\n")
    }

    // MARK: making the projects

    /// The executable each project gets (the same names run() uses)
    private static func executables(_ plan: Plan) -> [(part: Part, exe: String)] {
        guard let appPart = plan.parts.first(where: { $0.kind == .app }) else { return [] }
        let appExe = identifier(appPart.name, fallback: "ImportedApp")
        var out: [(part: Part, exe: String)] = [(part: appPart, exe: appExe)]
        for part in plan.parts where part.kind == .widget || part.kind == .share {
            var exe = identifier(part.name, fallback: part.kind == .widget ? "\(appExe)Widget" : "\(appExe)Share")
            if exe == appExe { exe += part.kind == .widget ? "Widget" : "Share" }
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
    static func conflicts(_ plan: Plan) -> [(name: String, project: NXProject)] {
        executables(plan).compactMap { item in
            existingProject(executable: item.exe, name: item.part.name).map { (name: item.part.name, project: $0) }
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
            for part in plan.parts where part.kind == .widget || part.kind == .share {
                var exe = identifier(part.name, fallback: part.kind == .widget ? "\(appExe)Widget" : "\(appExe)Share")
                if exe == appExe { exe += part.kind == .widget ? "Widget" : "Share" }
                let extExisting = replace ? existingProject(executable: exe, name: part.name) : nil
                let ext = try make(part, executable: exe, bundle: "\(appBundle).\(exe)", org: appBundle, shared: shared, into: projectsURL,
                                   existing: extExisting, notes: &notes)
                if extExisting == nil { created.append(ext) } else { replaced.append(ext) }
                ForkEmbeddedExtensions.setEmbedded(ext, in: app, on: true)
            }
            ForkPreflight.ensureEncryptionExempt(app)
        } catch {
            for p in created { try? FileManager.default.removeItem(at: p.url as URL) }
            try? FileManager.default.removeItem(at: plan.temp)
            throw error
        }
        try? FileManager.default.removeItem(at: plan.temp)
        return (replaced + created, notes)
    }

    static func discard(_ plan: Plan) {
        try? FileManager.default.removeItem(at: plan.temp)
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
                    continue
                }
                let rel = prefix + raw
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
        let display = (info["CFBundleDisplayName"] as? String).flatMap { $0.contains("$(") ? nil : $0 } ?? part.name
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
            var ns = extra["NSExtension"] as? [String: Any] ?? [:]
            ns["NSExtensionPointIdentifier"] = "com.apple.widgetkit-extension"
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
        let cleanEntitlements = clean(entitlements, executable: executable) as? [String: Any] ?? [:]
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
    func forkPresentAppZipPicker() {
        forkPickPurpose = .importAppZip
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.zip], asCopy: true)
        picker.delegate = self
        picker.modalPresentationStyle = .formSheet
        present(picker, animated: true)
    }

    func forkImportAppZip(_ url: URL) {
        let plan: ForkAppZipImport.Plan
        do {
            plan = try ForkAppZipImport.analyze(zip: url)
        } catch {
            NXAlertDiagnosticPresenter.notifyUser(with: .error, withMessage: error.localizedDescription, withDelay: 0.0)
            return
        }
        let alert = UIAlertController(title: "Import App from Zip", message: ForkAppZipImport.summary(plan), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in ForkAppZipImport.discard(plan) })
        alert.addAction(UIAlertAction(title: "Import", style: .default) { [weak self] _ in
            guard let self else { return }
            /* 1.1: projects with the same name: replace them, keep both, or stop */
            let conflicts = ForkAppZipImport.conflicts(plan)
            guard !conflicts.isEmpty else { self.forkRunAppZipImport(plan, replace: false); return }
            let names = conflicts.map { "• \($0.name)" }.joined(separator: "\n")
            let ask = UIAlertController(title: conflicts.count == 1 ? "A project with this name exists" : "Projects with these names exist",
                                        message: names + "\n\nReplace updates them with the zip's files (their Swift files are replaced; Config, bundle ID, name, icon and extensions stay). Keep Both creates new ones.",
                                        preferredStyle: .alert)
            ask.addAction(UIAlertAction(title: "Replace", style: .destructive) { _ in self.forkRunAppZipImport(plan, replace: true) })
            ask.addAction(UIAlertAction(title: "Keep Both", style: .default) { _ in self.forkRunAppZipImport(plan, replace: false) })
            ask.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in ForkAppZipImport.discard(plan) })
            DispatchQueue.main.async { self.present(ask, animated: true) }
        })
        present(alert, animated: true)
    }

    private func forkRunAppZipImport(_ plan: ForkAppZipImport.Plan, replace: Bool) {
            do {
                let result = try ForkAppZipImport.run(plan, replace: replace)
                ForkProjectIconLookup.clear()
                self.reloadProjectsFromDisk()
                let names = result.projects.map { $0.projectConfig.displayName ?? $0.projectConfig.executable ?? "" }.joined(separator: ", ")
                var text = (replace ? "Imported into: " : "Created: ") + "\(names)."
                if result.projects.count > 1 { text += "\n\nThe extensions are on in the app's Export › Extensions." }
                if !result.notes.isEmpty { text += "\n\n" + result.notes.joined(separator: "\n") }
                self.forkGitHubAlert("Imported", text)
            } catch {
                NXAlertDiagnosticPresenter.notifyUser(with: .error, withMessage: error.localizedDescription, withDelay: 0.0)
            }
    }
}
