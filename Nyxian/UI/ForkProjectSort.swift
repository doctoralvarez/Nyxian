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
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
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
