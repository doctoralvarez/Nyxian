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
 Fork doctoralvarez/Nyxian — version 1.1.1
 Changelog:
  - 1.1.1 (2026-12-29 20:35 America/Mazatlan): the version comes first from the file named like the app
    (EZStats.swift, ExtensionizerApp.swift, also the executable's name), then from the file whose code starts
    with @main (a line that begins with @main, not the word inside a template or a string), then from the
    Bundle Short Version. Before, EZStats showed 2.26.0 (the header of the file with @main, not the app's
    2.29.4) and Extensionizer 1.1.1 (a template file with "@main" inside a string).
  - 1.1.0 (2026-12-29 19:10 America/Mazatlan): ForkProjectVersion: the version each project really has, shown
    next to its name in the list. It is read from the header of the file with @main ("Version: 1.73.4", the
    one bumped with every change), else from the file named like the project, else from the project's Bundle
    Short Version. Read in the background, kept until the files change. Needs proper testing.
  - 1.0.0 (2026-12-28 19:10 America/Mazatlan): the projects list can be sorted by name (A-Z / Z-A), by size
    (largest / smallest first) or by last modification (newest / oldest first), or keep the order set by dragging
    (Manual). Size and date come from every file inside the project, measured in the background and kept in memory,
    so the list sorts again when they arrive. Dragging a project while another order is chosen switches to Manual
    and keeps the order as it was dragged. Needs proper testing.
*/

import UIKit

enum ForkProjectSort: String, CaseIterable {
    case manual, nameAZ, nameZA, sizeLargest, sizeSmallest, dateNewest, dateOldest

    private static let key = "fork.projectSort"

    static var current: ForkProjectSort {
        get { ForkProjectSort(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .manual }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }

    var title: String {
        switch self {
        case .manual: return "Manual (drag)"
        case .nameAZ: return "Name (A-Z)"
        case .nameZA: return "Name (Z-A)"
        case .sizeLargest: return "Size (largest first)"
        case .sizeSmallest: return "Size (smallest first)"
        case .dateNewest: return "Modified (newest first)"
        case .dateOldest: return "Modified (oldest first)"
        }
    }

    var symbol: String {
        switch self {
        case .manual: return "hand.draw"
        case .nameAZ, .nameZA: return "textformat"
        case .sizeLargest, .sizeSmallest: return "internaldrive"
        case .dateNewest, .dateOldest: return "clock"
        }
    }

    var needsMeasure: Bool {
        switch self {
        case .sizeLargest, .sizeSmallest, .dateNewest, .dateOldest: return true
        default: return false
        }
    }

    /// Size and newest modification of a project folder (all its files)
    struct Measure {
        let bytes: UInt64
        let modified: Date
    }

    private static var measures: [String: Measure] = [:]
    private static let lock = NSLock()
    private static var measuring = false

    static func measure(of url: URL) -> Measure? {
        lock.lock(); defer { lock.unlock() }
        return measures[url.path]
    }

    /// Measures every project folder in the background, then calls done on the main queue
    static func measureAll(_ urls: [URL], done: @escaping () -> Void) {
        lock.lock()
        if measuring { lock.unlock(); return }
        measuring = true
        lock.unlock()
        DispatchQueue.global(qos: .utility).async {
            var found: [String: Measure] = [:]
            let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey, .contentModificationDateKey]
            for url in urls {
                var bytes: UInt64 = 0
                var newest: Date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                if let walker = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys, options: [], errorHandler: { _, _ in true }) {
                    for case let file as URL in walker {
                        guard let v = try? file.resourceValues(forKeys: Set(keys)) else { continue }
                        if let d = v.contentModificationDate, d > newest { newest = d }
                        if v.isRegularFile == true {
                            let size: Int = v.totalFileAllocatedSize ?? v.fileSize ?? 0
                            bytes += UInt64(max(size, 0))
                        }
                    }
                }
                found[url.path] = Measure(bytes: bytes, modified: newest)
            }
            lock.lock()
            measures = found
            measuring = false
            lock.unlock()
            DispatchQueue.main.async { done() }
        }
    }

    /// The list in this order. Without a measure yet, size counts as 0 and the date as the folder's own.
    func sorted(_ list: [NXProject]) -> [NXProject] {
        func name(_ p: NXProject) -> String {
            let shown: String = p.projectConfig.displayName ?? ""
            return shown.isEmpty ? (p.url as URL).lastPathComponent : shown
        }
        func bytes(_ p: NXProject) -> UInt64 { ForkProjectSort.measure(of: p.url as URL)?.bytes ?? 0 }
        func date(_ p: NXProject) -> Date {
            if let m = ForkProjectSort.measure(of: p.url as URL) { return m.modified }
            return (try? (p.url as URL).resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        }
        func byName(_ a: NXProject, _ b: NXProject) -> Bool {
            name(a).localizedStandardCompare(name(b)) == .orderedAscending
        }
        switch self {
        case .manual: return list
        case .nameAZ: return list.sorted(by: byName)
        case .nameZA: return list.sorted { byName($1, $0) }
        case .sizeLargest: return list.sorted { bytes($0) != bytes($1) ? bytes($0) > bytes($1) : byName($0, $1) }
        case .sizeSmallest: return list.sorted { bytes($0) != bytes($1) ? bytes($0) < bytes($1) : byName($0, $1) }
        case .dateNewest: return list.sorted { date($0) != date($1) ? date($0) > date($1) : byName($0, $1) }
        case .dateOldest: return list.sorted { date($0) != date($1) ? date($0) < date($1) : byName($0, $1) }
        }
    }

    /// The menu of the sort button; chosen is called with the new order
    static func menu(chosen: @escaping (ForkProjectSort) -> Void) -> UIMenu {
        let now = current
        let groups: [[ForkProjectSort]] = [[.manual], [.nameAZ, .nameZA], [.sizeLargest, .sizeSmallest], [.dateNewest, .dateOldest]]
        var children: [UIMenuElement] = []
        for group in groups {
            var actions: [UIMenuElement] = []
            for option in group {
                let action = UIAction(title: option.title, image: UIImage(systemName: option.symbol), state: option == now ? .on : .off) { _ in
                    chosen(option)
                }
                actions.append(action)
            }
            children.append(UIMenu(title: "", options: .displayInline, children: actions))
        }
        return UIMenu(title: "Sort Projects", children: children)
    }
}


// MARK: - fork 1.1.0: the version shown next to each project's name

enum ForkProjectVersion {
    private struct Entry { let stamp: Double; let version: String? }
    private static var cache: [String: Entry] = [:]
    private static let lock = NSLock()
    private static let queue = DispatchQueue(label: "fork.project-version", qos: .utility)
    private static var working: Set<String> = []

    /// What is known now (nil while it is being read); `ready` runs on the main thread when it is read
    static func version(of project: NXProject, ready: @escaping () -> Void) -> String? {
        let root = (project.url as URL)
        let path = root.standardizedFileURL.path
        let stamp = folderStamp(root)
        lock.lock()
        let entry = cache[path]
        let busy = working.contains(path)
        lock.unlock()
        if let entry, entry.stamp == stamp { return entry.version }
        let plistVersion = project.projectConfig.originalDictionary["NXBundleShortVersion"] as? String
        if !busy {
            lock.lock(); working.insert(path); lock.unlock()
            queue.async {
                let names: [String] = [project.projectConfig.displayName ?? "", project.projectConfig.executable ?? "", root.lastPathComponent]
                let v = read(root, names: names, plist: plistVersion)
                lock.lock()
                cache[path] = Entry(stamp: stamp, version: v)
                working.remove(path)
                lock.unlock()
                DispatchQueue.main.async { ready() }
            }
        }
        return entry?.version
    }

    static func clear() {
        lock.lock(); cache.removeAll(); lock.unlock()
    }

    /// The newest change of the project folder and of its top-level files
    private static func folderStamp(_ root: URL) -> Double {
        let fm = FileManager.default
        var newest = ((try? fm.attributesOfItem(atPath: root.path))?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        if let items = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]) {
            for u in items {
                let d = (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0
                if d > newest { newest = d }
            }
        }
        let config = root.appendingPathComponent("Config/Project.plist")
        let c = ((try? fm.attributesOfItem(atPath: config.path))?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        return max(newest, c)
    }

    private static func read(_ root: URL, names: [String], plist: String?) -> String? {
        let fm = FileManager.default
        var files: [URL] = []
        if let e = fm.enumerator(at: root, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for case let u as URL in e {
                let rel = u.path.replacingOccurrences(of: root.path, with: "")
                if rel.contains("/Config/") || rel.contains("/.build/") || rel.contains("/Previews/") { continue }
                if u.pathExtension == "swift" { files.append(u) }
                if files.count > 400 { break }
            }
        }
        let simple: (String) -> String = { $0.lowercased().filter { $0.isLetter || $0.isNumber } }
        var wanted = Set<String>()
        for n in names where !simple(n).isEmpty { wanted.insert(simple(n)); wanted.insert(simple(n) + "app") }
        /* 1) the file named like the app */
        for f in files where wanted.contains(simple(f.deletingPathExtension().lastPathComponent)) {
            if let v = headerVersion(head(f, 6000)) { return v }
        }
        /* 2) the file whose code has @main */
        for f in files {
            let text = head(f, 400_000)
            if hasMainLine(text), let v = headerVersion(String(text.prefix(6000))) { return v }
        }
        if let plist, !plist.isEmpty { return plist }
        return nil
    }

    private static func head(_ file: URL, _ length: Int) -> String {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return "" }
        let data = handle.readData(ofLength: length)
        try? handle.close()
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? ""
    }

    /// A line of code that starts with @main (not "@main" inside a comment, template or string)
    private static func hasMainLine(_ text: String) -> Bool {
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("@main") { return true }
        }
        return false
    }

    /// "Version: 1.73.4" (also "Versión", "version 2.36.1") in the first lines of a file
    private static func headerVersion(_ text: String) -> String? {
        let lines = text.components(separatedBy: .newlines).prefix(60)
        guard let re = try? NSRegularExpression(pattern: "(?i)\\bversi(?:o|\u{00F3})n\\s*[:=]?\\s*v?(\\d+(?:\\.\\d+){1,3})") else { return nil }
        for line in lines {
            let ns = line as NSString
            if let m = re.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)), m.numberOfRanges > 1 {
                return ns.substring(with: m.range(at: 1))
            }
        }
        return nil
    }

}
