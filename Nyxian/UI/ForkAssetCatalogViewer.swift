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
  - 1.0.0 (2026-12-27 19:40 America/Mazatlan): compiled asset catalogs (Assets.car, any .car) open like a
    picture: every image inside (app icon renditions included) is drawn with Apple's own reader (CoreUI's
    CUICatalog, the one iOS uses for apps) into PNGs that Quick Look shows, one per swipe, named
    "<name> <w>x<h>@<scale>x". The project list also shows the icon of a project whose only icon is an
    Assets.car. Needs proper testing.
*/

import UIKit

enum ForkAssetCatalogViewer {
    struct Item {
        let name: String
        let image: CGImage
        let scale: CGFloat
    }

    static func isCatalog(_ url: URL) -> Bool {
        url.pathExtension.lowercased() == "car"
    }

    private static let coreUI: Bool = {
        dlopen("/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI", RTLD_NOW) != nil
    }()

    // MARK: Objective-C calls by selector (CoreUI has no public header)

    private typealias AllocFn = @convention(c) (AnyClass, Selector) -> Unmanaged<AnyObject>?
    private typealias InitURLFn = @convention(c) (AnyObject, Selector, NSURL, UnsafeMutablePointer<NSError?>?) -> Unmanaged<AnyObject>?
    private typealias ObjectFn = @convention(c) (AnyObject, Selector) -> Unmanaged<AnyObject>?
    private typealias ObjectArgFn = @convention(c) (AnyObject, Selector, AnyObject) -> Unmanaged<AnyObject>?
    private typealias ImageFn = @convention(c) (AnyObject, Selector) -> Unmanaged<CGImage>?
    private typealias DoubleFn = @convention(c) (AnyObject, Selector) -> Double

    private static func imp<T>(_ object: AnyObject, _ name: String, as type: T.Type) -> T? {
        let sel = NSSelectorFromString(name)
        guard let cls = object_getClass(object), class_respondsToSelector(cls, sel),
              let raw = class_getMethodImplementation(cls, sel) else { return nil }
        return unsafeBitCast(raw, to: type)
    }

    private static func catalog(_ url: URL) -> AnyObject? {
        guard coreUI, let cls = NSClassFromString("CUICatalog") else { return nil }
        let allocSel = NSSelectorFromString("alloc")
        let initSel = NSSelectorFromString("initWithURL:error:")
        guard let meta = object_getClass(cls),
              class_respondsToSelector(meta, allocSel),
              class_respondsToSelector(cls, initSel) else { return nil }
        guard let allocIMP = class_getMethodImplementation(meta, allocSel),
              let initIMP = class_getMethodImplementation(cls, initSel) else { return nil }
        let alloc = unsafeBitCast(allocIMP, to: AllocFn.self)
        let initURL = unsafeBitCast(initIMP, to: InitURLFn.self)
        guard let fresh = alloc(cls, allocSel) else { return nil }
        var error: NSError?
        /* alloc's reference is consumed by init; init's result is ours */
        return initURL(fresh.takeUnretainedValue(), initSel, url as NSURL, &error)?.takeRetainedValue()
    }

    private static func names(_ catalog: AnyObject) -> [String] {
        guard let call = imp(catalog, "allImageNames", as: ObjectFn.self),
              let list = call(catalog, NSSelectorFromString("allImageNames"))?.takeUnretainedValue() as? [String] else { return [] }
        return Array(Set(list)).sorted()
    }

    private static func renditions(_ catalog: AnyObject, _ name: String) -> [AnyObject] {
        guard let call = imp(catalog, "imagesWithName:", as: ObjectArgFn.self),
              let list = call(catalog, NSSelectorFromString("imagesWithName:"), name as NSString)?.takeUnretainedValue() as? [AnyObject] else { return [] }
        return list
    }

    private static func cgImage(_ named: AnyObject) -> CGImage? {
        guard let call = imp(named, "image", as: ImageFn.self) else { return nil }
        return call(named, NSSelectorFromString("image"))?.takeUnretainedValue()
    }

    private static func scale(_ named: AnyObject) -> CGFloat {
        guard let call = imp(named, "scale", as: DoubleFn.self) else { return 1 }
        let value = call(named, NSSelectorFromString("scale"))
        return value > 0 ? CGFloat(value) : 1
    }

    // MARK: Reading

    /// Every bitmap in the catalog (one per name, size and scale)
    static func items(in url: URL) -> [Item] {
        var out: [Item] = []
        var seen = Set<String>()
        if let catalog = catalog(url) {
            for name in names(catalog) {
                for rendition in renditions(catalog, name) {
                    guard let image = cgImage(rendition) else { continue }
                    let s = scale(rendition)
                    let key = "\(name)|\(image.width)x\(image.height)|\(s)"
                    if seen.insert(key).inserted { out.append(Item(name: name, image: image, scale: s)) }
                }
            }
        }
        if out.isEmpty {
            /* without CoreUI: the catalog as a bundle's, by the names an app icon usually has */
            out = bundleFallback(url)
        }
        return out.sorted { a, b in
            a.name == b.name ? a.image.width > b.image.width : a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    private static func bundleFallback(_ url: URL) -> [Item] {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent("AssetCatalogBundle-\(UUID().uuidString).bundle")
        defer { try? fm.removeItem(at: folder) }
        guard (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil,
              (try? fm.copyItem(at: url, to: folder.appendingPathComponent("Assets.car"))) != nil,
              let bundle = Bundle(url: folder) else { return [] }
        var out: [Item] = []
        for name in ["AppIcon", "AppIcon60x60", "AppIcon76x76", "AppIcon83.5x83.5", "AppIcon-Dark", "AppIcon-Tinted", "AccentColor"] {
            if let image = UIImage(named: name, in: bundle, compatibleWith: nil), let cg = image.cgImage {
                out.append(Item(name: name, image: cg, scale: image.scale))
            }
        }
        return out
    }

    /// The biggest app-icon bitmap (names starting with "AppIcon", else the biggest square one)
    static func appIcon(in url: URL) -> CGImage? {
        let all = items(in: url)
        let icons = all.filter { $0.name.hasPrefix("AppIcon") && !$0.name.lowercased().contains("tinted") && !$0.name.lowercased().contains("dark") }
        let pool = icons.isEmpty ? all.filter { $0.image.width == $0.image.height && $0.image.width >= 60 } : icons
        return pool.max { $0.image.width < $1.image.width }?.image
    }

    // MARK: Files for Quick Look and the project list

    private static func pngData(_ image: CGImage) -> Data? {
        UIImage(cgImage: image).pngData()
    }

    private static func safe(_ name: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        return name.components(separatedBy: bad).joined(separator: "_")
    }

    /// PNGs of every image, in a new folder of the temporary directory (empty when nothing could be read)
    static func exportPNGs(of url: URL) -> [URL] {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent("AssetCatalogPreview")
        try? fm.removeItem(at: base)
        let folder = base.appendingPathComponent(UUID().uuidString)
        guard (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return [] }
        var files: [URL] = []
        for item in items(in: url) {
            let scaleText = item.scale == item.scale.rounded() ? "\(Int(item.scale))" : "\(item.scale)"
            let fileName = safe("\(item.name) \(item.image.width)x\(item.image.height)@\(scaleText)x") + ".png"
            let file = folder.appendingPathComponent(fileName)
            if let data = pngData(item.image), (try? data.write(to: file, options: .atomic)) != nil { files.append(file) }
        }
        return files
    }

    /// The app icon of a catalog as a PNG in the caches (redrawn only when the catalog changes)
    static func cachedIconFile(of url: URL) -> URL? {
        let fm = FileManager.default
        let attributes = try? fm.attributesOfItem(atPath: url.path)
        let stamp = Int((attributes?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)
        let size = (attributes?[.size] as? NSNumber)?.intValue ?? 0
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let folder = caches.appendingPathComponent("AssetCatalogIcons")
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let key = "\(url.path)|\(stamp)|\(size)".utf8.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1)) &* 1099511628211 }
        let file = folder.appendingPathComponent(String(key, radix: 16) + ".png")
        if fm.fileExists(atPath: file.path) { return file }
        guard let icon = appIcon(in: url), let data = pngData(icon), (try? data.write(to: file, options: .atomic)) != nil else { return nil }
        return file
    }
}
