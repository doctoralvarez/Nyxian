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
 Fork doctoralvarez/Nyxian — version 1.15.0
 Changelog:
  - 1.15.0 (2027-01-01 23:55 America/Mazatlan): TestFlight: when Apple answers 409 "Tester(s) cannot
    be assigned" on an internal group, Nyxian finds out why: if the person is a team user without access
    to that app (common with a new app when the user is not set to "All apps"), it gives them access to it
    and tries again; otherwise it says plainly which cause it is (not a team user / invitation not accepted,
    build still processing). Needs proper testing with a real App Store Connect team.
  - 1.14.0 (2026-12-31 19:30 America/Mazatlan): several uploads at the same time (two apps sent one after the other): every
    upload sent is remembered on its own (ForkXcodeOnMac.pendings, by request; the one of 1.6.0 moves in by itself),
    its progress is shared (live / finished, with a notification) so every App Store Connect window lists each
    upload in its own row, and one upload ending no longer forgets the other. Needs proper testing.
  - 1.13.0 (2026-12-29 19:55 America/Mazatlan): the upload sends the app's name too (input "app"): the run is
    named "App Store (Xcode) <request> · <app>", so My Henge compares it with that app's previous upload and
    Recent Uploads reads the name from it.
  - 1.12.0 (2026-12-29 16:45 America/Mazatlan): ForkXcodeOnMac.recentUploads(): the last 3 App Store (Xcode)
    runs with what happened (running, uploaded, failed, cut off, cancelled), the step reached, the app (each
    upload sent is remembered by its request), time and length, and the GitHub page to open. Needs proper testing.
  - 1.11.0 (2026-12-20 17:10 America/Mazatlan): ForkBuildNumbers: every upload of each app is remembered
    (version, build, uploaded or why not). Before an upload the build goes past
    every build App Store Connect has for that version and every earlier upload
    of it; when Apple already approved that version (or closed its train) the
    version goes to the next one (1.0 → 1.0.1). Xcode's "build already used" /
    "version closed" errors are recognized from its log.
  - 1.10.0 (2026-12-20 15:55 America/Mazatlan): the Preflight window has its action (Xcode → App Store
    Connect) at the top too, so it is one tap without scrolling.
  - 1.9.0 (2026-12-17 21:10 America/Mazatlan): ForkTestFlight has what the new TestFlight Testers screen
    needs: an app's groups, a group's testers, your team's users, add and remove
    a tester, the internal group "Yo" of any app. "Testers of all my apps"
    (ForkTestFlight.everyone): after each Xcode on Mac upload those people are
    put in the app's group "Yo" too, next to you, so new apps reach them by
    themselves.
  - 1.8.1 (2026-12-17 19:40 America/Mazatlan): Refresh State on an upload sent more than 75 min ago said
    "No answer from the Mac in 75 minutes" without looking, even when the Mac had
    answered (Mi Examen 1.1 (3) had been uploaded fine). Now it always reads the
    private release once first.
  - 1.8.0 (2026-12-17 18:55 America/Mazatlan): Preflight for Xcode on Mac compiles the app in Nyxian
    first (ForkCompileCheck, the same quiet build as Compile on Save): an error in
    the code is listed with its file right there, before the projects go to the
    Mac.
  - 1.7.0 (2026-12-17 16:25 America/Mazatlan): Refresh State no longer goes back to "Waiting for a Mac"
    for a moment while the Mac replaces <request>-status.json: the last progress
    seen is kept (Pending.lastStatus). New ForkXcodeOnMac.cancel(): cancels the
    App Store (Xcode) run of this upload on GitHub (found by its run-name, which
    carries the request), stops following it and cleans its files on the private
    release, so you can turn on your Mac and send it again.
  - 1.6.0 (2026-12-15 21:03 America/Mazatlan): an upload sent to Xcode is remembered
    (request, app, version, build, mode, when) until its answer is read, so
    closing Nyxian or installing another version of it does not lose it:
    Last upload shows it again and Refresh State (or opening the screen)
    goes on following it — the Mac, the step, the percentage, or how it
    ended (ForkXcodeOnMac.Pending, resume()).
  - 1.5.0 (2026-12-15 20:39 America/Mazatlan): Last upload follows Xcode while it works:
    which Mac (your Mac, self-hosted, with its name — or GitHub's), the step
    and target (compiling Swift, linking, signing, uploading…), a bar with an
    approximate percentage and the minutes, read every 15 s from
    <request>-status.json that the App Store (Xcode) workflow writes on the
    private release. The upload's percentage is Xcode's own when it prints it.
  - 1.4.1 (2026-11-23): TestFlight: Apple answers 409 "Tester(s) cannot be
    assigned" while the app has no processed build yet; Nyxian says it will
    add you once the build is ready (and does, see ForkAppStoreConnect 1.5.1).
  - 1.4.0 (2026-11-23): an app asking for iCloud gets a ⓘ in Preflight that
    copies its container's name (iCloud.<bundle id>) and opens
    developer.apple.com › Identifiers › iCloud Containers, where + makes it
    (Apple's API cannot); Xcode on Mac then assigns it to the App ID.
  - 1.3.0 (2026-11-23): your rule for all your apps: export compliance is
    declared ITSAppUsesNonExemptEncryption = NO (Info-extra.plist) wherever an
    app project lacks it (a YES you wrote stays). TestFlight: after Xcode on
    Mac uploads, Nyxian makes sure the app has the internal group "Yo" with
    automatic distribution and you in it (ForkTestFlight), so each new build
    reaches the TestFlight app by itself (each new app still sends its one
    invitation e-mail to accept).
  - 1.2.2 (2026-11-23): the answer from the Mac carries Xcode's result lines
    (** ARCHIVE SUCCEEDED ** …) for Last Upload.
  - 1.2.1 (2026-11-22): the Xcode log in Files › Nyxian › AppStoreConnect is
    named after the app (Xcode-<App>-log.txt), not its project folder's ID.
  - 1.2.0 (2026-11-22): "No app … in App Store Connect" has a fix: Nyxian
    registers the bundle ID at Apple (the API can do that, not the app record),
    copies it and opens App Store Connect's Apps page, where + › New App takes
    it from the list. Apple's API cannot create the app record itself.
  - 1.1.1 (2026-11-22): Increased Memory Limit and Extended Virtual Addressing
    in Preflight: asked for per project; Xcode on Mac's signing turns them on.
  - 1.1.0 (2026-11-22): iCloud and Push Notifications only where asked for:
    Preflight lists what each project (app or widget) asks for in Export ›
    Capabilities and whether its App ID has it at Apple; Xcode on Mac turns
    those on for exactly those bundle IDs before Xcode signs. A widget's iCloud
    uses its app's container. The entitlements of an .ipa are read from each
    bundle's signature.
  - 1.0.0 (2026-11-22): App Store preflight and "Xcode on Mac".
    Preflight looks at what would go to App Store Connect, before a build
    number is spent: for a project (the app and the extensions its Export
    embeds) and for an .ipa. Each finding says what Apple would answer (its
    ITMS code where it has one) and, when Nyxian can, fixes it in the project:
    privacy manifest (PrivacyInfo.xcprivacy with the required-reason APIs the
    code uses), iPad orientations and launch screen (Info-extra.plist),
    export compliance (ITSAppUsesNonExemptEncryption, after you confirm) and
    the build number (higher than App Store Connect's last one).
    Nyxian never writes DTXcode / DTXcodeBuild / DTSDKBuild: they say which
    Xcode built the app, and an .ipa from Nyxian was not built by Xcode
    (ITMS-90534). That last step goes to "Xcode on Mac": the projects go to
    the private repository, the App Store (Xcode) workflow makes an Xcode
    project of them on your Mac (GitHub's when yours is off), and Xcode
    archives, signs and uploads the app. Then the build's processing in App
    Store Connect is followed.
*/

import UIKit
import Foundation

// MARK: - Findings

struct ForkPreflightFinding {
    enum Level: Int { case error = 0, warning, info, ok }
    let level: Level
    let code: String?
    let title: String
    let detail: String
    var fix: ForkPreflightFix? = nil
}

enum ForkPreflightFix {
    /// keys merged into the project's Info-extra.plist
    case infoExtra(project: URL, keys: [String: Any], label: String)
    /// ITSAppUsesNonExemptEncryption = NO, asked first (it is your declaration to Apple)
    case encryptionExempt(project: URL)
    /// Resources/PrivacyInfo.xcprivacy with these categories and reasons
    case privacyManifest(project: URL, categories: [String: [String]])
    /// Config/Project.plist NXBundleVersion
    case build(project: URL, value: String)
    /// registers the bundle ID, copies it and opens App Store Connect › Apps (the record itself is made there)
    case appRecord(bundleID: String, name: String)
    /// copies the iCloud container's name and opens developer.apple.com › iCloud Containers
    case iCloudContainer(ids: [String])

    var label: String {
        switch self {
        case .infoExtra(_, _, let label): return label
        case .encryptionExempt: return "Declare standard encryption only"
        case .privacyManifest: return "Add to PrivacyInfo.xcprivacy"
        case .build(_, let value): return "Set the build to \(value)"
        case .appRecord: return "Register the bundle ID, copy it and open App Store Connect › Apps"
        case .iCloudContainer: return "Copy the container's name and open iCloud Containers at developer.apple.com"
        }
    }
}

// MARK: - Preflight

enum ForkPreflight {

    // what Apple's scan looks for (required-reason APIs) and the reason most apps give
    struct ReasonAPI { let category: String; let tokens: [String]; let reasons: [String]; let what: String }
    static let reasonAPIs: [ReasonAPI] = [
        ReasonAPI(category: "NSPrivacyAccessedAPICategoryUserDefaults",
                  tokens: ["UserDefaults", "NSUserDefaults", "AppStorage"],
                  reasons: ["CA92.1"], what: "UserDefaults / @AppStorage"),
        ReasonAPI(category: "NSPrivacyAccessedAPICategoryFileTimestamp",
                  tokens: ["creationDate", "modificationDate", "contentModificationDateKey", "creationDateKey",
                           "NSFileCreationDate", "NSFileModificationDate", "getattrlist", "fstatat", "lstat(", "fstat(", " stat("],
                  reasons: ["C617.1"], what: "file dates (creationDate, modificationDate, stat)"),
        ReasonAPI(category: "NSPrivacyAccessedAPICategorySystemBootTime",
                  tokens: ["systemUptime", "mach_absolute_time"],
                  reasons: ["35F9.1"], what: "systemUptime / mach_absolute_time"),
        ReasonAPI(category: "NSPrivacyAccessedAPICategoryDiskSpace",
                  tokens: ["volumeAvailableCapacity", "volumeTotalCapacity", "NSFileSystemFreeSize", "NSFileSystemSize", "statfs", "statvfs"],
                  reasons: ["E174.1"], what: "free disk space"),
        ReasonAPI(category: "NSPrivacyAccessedAPICategoryActiveKeyboards",
                  tokens: ["activeInputModes"],
                  reasons: ["54BD.1"], what: "activeInputModes"),
    ]

    // APIs that need a purpose string in Info.plist (ITMS-90683)
    static let purposeStrings: [(tokens: [String], key: String, what: String)] = [
        (["AVCaptureDevice", "AVCaptureSession", "sourceType = .camera", ".camera)"], "NSCameraUsageDescription", "the camera"),
        (["PHPhotoLibrary", "PHAssetChangeRequest", "UIImageWriteToSavedPhotosAlbum"], "NSPhotoLibraryUsageDescription", "the photo library"),
        (["CLLocationManager"], "NSLocationWhenInUseUsageDescription", "location"),
        (["AVAudioRecorder", "requestRecordPermission", "AVAudioApplication.requestRecordPermission"], "NSMicrophoneUsageDescription", "the microphone"),
        (["SFSpeechRecognizer"], "NSSpeechRecognitionUsageDescription", "speech recognition"),
        (["CNContactStore"], "NSContactsUsageDescription", "contacts"),
        (["EKEventStore"], "NSCalendarsFullAccessUsageDescription", "calendars (or NSRemindersFullAccessUsageDescription for reminders)"),
        (["HKHealthStore"], "NSHealthShareUsageDescription", "Health"),
        (["CBCentralManager", "CBPeripheralManager"], "NSBluetoothAlwaysUsageDescription", "Bluetooth"),
        (["LAContext"], "NSFaceIDUsageDescription", "Face ID"),
        (["CMMotionManager", "CMPedometer"], "NSMotionUsageDescription", "motion"),
        (["NFCNDEFReaderSession", "NFCTagReaderSession"], "NFCReaderUsageDescription", "NFC"),
    ]

    static let allOrientations = [
        "UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown",
        "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight",
    ]

    // MARK: project helpers

    static func infoExtraURL(_ project: URL) -> URL { project.appendingPathComponent("Info-extra.plist") }

    static func readPlist(_ url: URL) -> [String: Any] {
        guard let data = try? Data(contentsOf: url),
              let p = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] else { return [:] }
        return p
    }

    static func writePlist(_ value: [String: Any], to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: value, format: .xml, options: 0)
        try data.write(to: url, options: .atomic)
    }

    /// The Info.plist the app gets: NXBundleInfo with Info-extra.plist (NXProject joins them)
    static func info(of project: NXProject) -> [String: Any] {
        NXProject(url: project.url)?.projectConfig.infoDictionary as? [String: Any] ?? project.projectConfig.infoDictionary as? [String: Any] ?? [:]
    }

    static func sources(of project: NXProject) -> String {
        var text = ""
        for url in ProjectFileIndex.files(in: project.url as URL) where ["swift", "m", "mm", "c", "cpp", "h"].contains(url.pathExtension) {
            if let s = try? String(contentsOf: url, encoding: .utf8) { text += s + "\n" }
        }
        return text
    }

    /// Every file of a project (images, xcprivacy, …), hidden ones left out
    static func allFiles(in root: URL) -> [URL] {
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else { return [] }
        var out: [URL] = []
        for case let url as URL in e where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true { out.append(url) }
        return out
    }

    static func privacyManifests(in project: URL) -> [URL] {
        allFiles(in: project).filter { $0.lastPathComponent == "PrivacyInfo.xcprivacy" }
    }

    /// categories → reasons already declared in a bundle's PrivacyInfo.xcprivacy
    static func declared(_ plist: [String: Any]) -> [String: [String]] {
        var out: [String: [String]] = [:]
        for item in plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? [] {
            if let c = item["NSPrivacyAccessedAPIType"] as? String {
                out[c] = item["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? []
            }
        }
        return out
    }

    static func projectPlist(_ project: URL) -> [String: Any] { readPlist(project.appendingPathComponent("Config/Project.plist")) }

    static func versions(_ project: NXProject) -> (version: String, build: String) {
        let p = projectPlist(project.url as URL)
        let build = p["NXBundleVersion"] as? String ?? "1.0"
        let version = p["NXBundleShortVersion"] as? String ?? build
        return (version, build)
    }

    static func nextBuild(after builds: [String], current: String) -> String {
        func parts(_ s: String) -> [Int] { s.split(separator: ".").map { Int($0) ?? 0 } }
        func less(_ a: [Int], _ b: [Int]) -> Bool {
            for i in 0..<max(a.count, b.count) {
                let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
                if x != y { return x < y }
            }
            return false
        }
        var top = parts(current)
        for b in builds where less(top, parts(b)) { top = parts(b) }
        if top.isEmpty { return "1" }
        top[top.count - 1] += 1
        return top.map(String.init).joined(separator: ".")
    }

    // MARK: project (Xcode on Mac, and what Export puts in an .ipa)

    static func check(project app: NXProject, forXcode: Bool) async -> [ForkPreflightFinding] {
        var out: [ForkPreflightFinding] = []
        let root = app.url as URL
        let name = app.projectConfig.displayName ?? root.lastPathComponent
        let bundleID = app.projectConfig.bundleid ?? ""
        let info = info(of: app)
        let (version, build) = versions(app)

        if bundleID.range(of: #"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$"#, options: .regularExpression) == nil {
            out.append(.init(level: .error, code: nil, title: "Bundle ID \"\(bundleID)\"",
                             detail: "App Store Connect takes letters, digits, \"-\" and dots (com.you.app)."))
        }
        if version.range(of: #"^\d+(\.\d+){0,2}$"#, options: .regularExpression) == nil {
            out.append(.init(level: .error, code: "ITMS-90060", title: "Version \"\(version)\"",
                             detail: "The version (CFBundleShortVersionString) is up to three numbers with dots, like 1.2 or 1.2.3."))
        }
        if build.range(of: #"^\d+(\.\d+){0,2}$"#, options: .regularExpression) == nil {
            out.append(.init(level: .error, code: nil, title: "Build \"\(build)\"",
                             detail: "The build (CFBundleVersion) is up to three numbers with dots."))
        }

        // 1.11.0: the last uploads of this app, as Nyxian remembers them
        if forXcode {
            let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
            if let ok = ForkBuildNumbers.lastSuccess(bundleID) {
                out.append(.init(level: .ok, code: nil, title: "Last upload: \(ok.version) (\(ok.build))",
                                 detail: "Uploaded \(f.string(from: ok.date)). This one goes as \(version) (\(build))."))
            }
            if let bad = ForkBuildNumbers.lastFailure(bundleID), bad.date > (ForkBuildNumbers.lastSuccess(bundleID)?.date ?? .distantPast) {
                let why = ["build": "Apple already had that build", "version": "Apple had closed that version"][bad.problem ?? ""] ?? "Xcode stopped"
                out.append(.init(level: .info, code: nil, title: "Last try: \(bad.version) (\(bad.build)) did not go up",
                                 detail: "\(f.string(from: bad.date)): \(why). The numbers are moved past it before each upload."))
            }
        }

        // 1.8.0: the app compiles in Nyxian first, so an error in the code shows here, not after a trip to the Mac
        if forXcode {
            let compiled = await ForkCompileCheck.run(app)
            switch compiled.ok {
            case .some(true):
                out.append(.init(level: .ok, code: nil, title: "\(name) compiles in Nyxian",
                                 detail: "Its widgets and extensions are compiled by Xcode on the Mac."))
            case .some(false):
                out.append(.init(level: .error, code: nil, title: "\(name) does not compile in Nyxian",
                                 detail: compiled.errors.joined(separator: "\n") + "\nXcode on the Mac would most likely stop at the same place: fix it (the editor's Issues list has the lines), then Preflight again."))
            case .none:
                out.append(.init(level: .info, code: nil, title: "Not compiled in Nyxian now",
                                 detail: compiled.errors.joined(separator: " ") + " Xcode on the Mac compiles it anyway."))
            }
        }

        // App Store Connect: the app record and the builds it already has
        if ForkASCAccount.isConfigured {
            do {
                if let record = try await ForkASCAPI.app(bundleID: bundleID) {
                    let q = version.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? version
                    let json = try await ForkASCAPI.request("GET", "/v1/builds?filter[app]=\(record.id)&filter[preReleaseVersion.version]=\(q)&fields[builds]=version&limit=200")
                    let builds = (json["data"] as? [[String: Any]] ?? []).compactMap { ($0["attributes"] as? [String: Any])?["version"] as? String }
                    let next = nextBuild(after: builds, current: build)
                    if builds.contains(build) || next != nextBuild(after: [], current: build) {
                        out.append(.init(level: .error, code: "ITMS-90189",
                                         title: "Build \(build) of \(version) is already in App Store Connect",
                                         detail: "Each upload needs a higher build number than the ones Apple has (\(builds.prefix(5).joined(separator: ", "))).",
                                         fix: .build(project: root, value: next)))
                    } else {
                        out.append(.init(level: .ok, code: nil, title: "\(record.name) is in App Store Connect",
                                         detail: "Version \(version), build \(build): not uploaded before."))
                    }
                } else {
                    out.append(.init(level: .error, code: nil, title: "No app \(bundleID) in App Store Connect",
                                     detail: "Create it once: App Store Connect › Apps › + › New App. Apple's API cannot make the app record; ⓘ registers the bundle ID so it is in New App's list, copies it and opens that page.",
                                     fix: .appRecord(bundleID: bundleID, name: name)))
                }
            } catch {
                out.append(.init(level: .warning, code: nil, title: "App Store Connect not checked", detail: error.localizedDescription))
            }
        } else {
            out.append(.init(level: .info, code: nil, title: "App Store Connect not checked",
                             detail: "Add the API key above to check the app record and the build numbers already used."))
        }

        // icon
        let iconURL = ForkAssetCatalog.iconURL(root)
        if let image = UIImage(contentsOfFile: iconURL.path), let cg = image.cgImage {
            if cg.width != 1024 || cg.height != 1024 {
                out.append(.init(level: .error, code: "ITMS-90022", title: "App icon is \(cg.width)×\(cg.height)",
                                 detail: "Config/AppIcon.png has to be 1024×1024."))
            }
            let alpha = cg.alphaInfo
            if alpha != .none && alpha != .noneSkipFirst && alpha != .noneSkipLast {
                out.append(.init(level: forXcode ? .info : .warning, code: "ITMS-90717", title: "App icon has transparency",
                                 detail: forXcode ? "Xcode on Mac flattens it (no alpha) before compiling the icon." : "The App Store icon can't have an alpha channel: save Config/AppIcon.png without transparency, then App Icon above again."))
            }
            if !forXcode && !ForkAssetCatalog.isCurrent(root) {
                out.append(.init(level: .error, code: "ITMS-90713", title: "Assets.car not compiled for this icon",
                                 detail: "App Icon (Assets.car) above, then Export again. Xcode on Mac does this by itself."))
            }
        } else {
            out.append(.init(level: .error, code: "ITMS-90022", title: "No app icon",
                             detail: "Put a 1024×1024 PNG at \(name)/Config/AppIcon.png (Export › Set App Icon)."))
        }

        // iPad
        let families = (info["UIDeviceFamily"] as? [Any])?.compactMap { ($0 as? NSNumber)?.intValue } ?? [1, 2]
        if families.contains(2) && (info["UIRequiresFullScreen"] as? Bool) != true {
            let ipad = (info["UISupportedInterfaceOrientations~ipad"] as? [String]) ?? (info["UISupportedInterfaceOrientations"] as? [String]) ?? []
            if Set(ipad) != Set(allOrientations) {
                out.append(.init(level: .error, code: "ITMS-90474", title: "iPad needs all four orientations",
                                 detail: "An iPad app with multitasking supports portrait, upside down and both landscapes (or sets UIRequiresFullScreen).",
                                 fix: .infoExtra(project: root, keys: ["UISupportedInterfaceOrientations~ipad": allOrientations], label: "Add the four iPad orientations")))
            }
        }
        if info["UILaunchScreen"] == nil && info["UILaunchStoryboardName"] == nil {
            out.append(.init(level: forXcode ? .warning : .error, code: "ITMS-90475", title: "No launch screen",
                             detail: "iPad multitasking needs a launch screen. An empty UILaunchScreen is the plain one SwiftUI apps use.",
                             fix: .infoExtra(project: root, keys: ["UILaunchScreen": [String: Any]()], label: "Add an empty UILaunchScreen")))
        }

        // export compliance: your rule, NO in every app that does not say otherwise
        if info["ITSAppUsesNonExemptEncryption"] == nil {
            if ensureEncryptionExempt(app) {
                out.append(.init(level: .ok, code: nil, title: "Export compliance: NO",
                                 detail: "ITSAppUsesNonExemptEncryption = NO written to Info-extra.plist (standard encryption only, as you set for all your apps). Change it there if an app ever has encryption of its own."))
            } else {
                out.append(.init(level: .warning, code: nil, title: "Export compliance not declared",
                                 detail: "Without ITSAppUsesNonExemptEncryption, App Store Connect asks about encryption for every build.",
                                 fix: .encryptionExempt(project: root)))
            }
        } else if (info["ITSAppUsesNonExemptEncryption"] as? Bool) == false {
            out.append(.init(level: .ok, code: nil, title: "Export compliance: NO", detail: "ITSAppUsesNonExemptEncryption = NO."))
        }

        // privacy manifest and purpose strings, for the app and each extension
        let extensions = ForkEmbeddedExtensions.embedded(in: app)
        let appGroups = !(ForkAppEntitlements.read(app)["com.apple.security.application-groups"] as? [String] ?? []).isEmpty
        for project in [app] + extensions {
            let label = project === app ? name : (project.projectConfig.displayName ?? (project.url as URL).lastPathComponent)
            let text = sources(of: project)
            var have: [String: [String]] = [:]
            for url in privacyManifests(in: project.url as URL) {
                for (k, v) in declared(readPlist(url)) { have[k, default: []] += v }
            }
            var missing: [String: [String]] = [:]
            var what: [String] = []
            for api in reasonAPIs where api.tokens.contains(where: { text.contains($0) }) {
                if have[api.category] == nil {
                    var reasons = api.reasons
                    if api.category == "NSPrivacyAccessedAPICategoryUserDefaults" && appGroups && text.contains("suiteName") { reasons.append("1C8F.1") }
                    missing[api.category] = reasons
                    what.append(api.what)
                }
            }
            if !missing.isEmpty {
                out.append(.init(level: .error, code: "ITMS-91053", title: "\(label): required-reason APIs not declared",
                                 detail: "The code uses \(what.joined(separator: ", ")). Each bundle declares them in PrivacyInfo.xcprivacy with Apple's reason codes (\(missing.values.flatMap { $0 }.joined(separator: ", "))): check they say what your app does.",
                                 fix: .privacyManifest(project: project.url as URL, categories: missing)))
            } else if !have.isEmpty || reasonAPIs.contains(where: { $0.tokens.contains(where: { text.contains($0) }) }) {
                out.append(.init(level: .ok, code: nil, title: "\(label): privacy manifest", detail: "The required-reason APIs the code uses are declared."))
            }
            if project === app {
                for p in purposeStrings where p.tokens.contains(where: { text.contains($0) }) && info[p.key] == nil {
                    out.append(.init(level: .warning, code: "ITMS-90683", title: "No \(p.key)",
                                     detail: "The code seems to use \(p.what). iOS shows this text when it asks permission; write what your app does with it in Info-extra.plist (Apple rejects vague ones)."))
                }
            }
        }

        // iCloud, Push Notifications: only where Export › Capabilities asks for them
        for project in [app] + extensions {
            let isApp = project === app
            let label = isApp ? name : (project.projectConfig.displayName ?? (project.url as URL).lastPathComponent)
            let id = isApp ? bundleID : "\(bundleID).\(ForkEmbeddedExtensions.suffix(of: project))"
            let asked = ForkASCProvisioning.requested(ForkAppEntitlements.read(project))
            let names = (asked.iCloud ? ["iCloud"] : []) + (asked.push ? ["Push Notifications"] : [])
            let memoryNames = (asked.memory ? ["Increased Memory Limit"] : []) + (asked.addressing ? ["Extended Virtual Addressing"] : [])
            if !memoryNames.isEmpty {
                out.append(.init(level: .info, code: nil, title: "\(label): \(memoryNames.joined(separator: " and "))",
                                 detail: "Asked for in Export › Capabilities. Apple's App Store Connect API cannot turn these on; Xcode on Mac's automatic signing does, for \(id). With the .ipa upload, turn it on once for the App ID at developer.apple.com (or GetMoreRam).\(isApp ? "" : " A widget runs with iOS's widget memory budget regardless.")"))
            }
            guard !names.isEmpty else { continue }
            var atApple = "Xcode on Mac turns it on for \(id) before signing."
            if ForkASCAccount.isConfigured, let have = try? await ForkPreflight.capabilities(of: id) {
                let missing = (asked.iCloud && !have.contains("ICLOUD") ? ["iCloud"] : []) + (asked.push && !have.contains("PUSH_NOTIFICATIONS") ? ["Push Notifications"] : [])
                atApple = missing.isEmpty ? "On for \(id) at Apple." : "Not on yet for \(id) at Apple (\(missing.joined(separator: ", "))): Xcode on Mac and the .ipa upload turn it on."
            }
            var detail = "Asked for in Export › Capabilities of \(label). \(atApple)"
            if asked.iCloud {
                detail += " iCloud container: \(isApp ? asked.containers.joined(separator: ", ") : "the app's") — create it once at developer.apple.com › Identifiers › iCloud Containers if it is new (the API cannot)."
            }
            if asked.push { detail += " Your server still needs an APNs key (developer.apple.com › Keys) to send notifications." }
            out.append(.init(level: .info, code: nil, title: "\(label): \(names.joined(separator: " and "))", detail: detail,
                             fix: asked.iCloud && isApp && !asked.containers.isEmpty ? .iCloudContainer(ids: asked.containers) : nil))
        }

        // extensions
        for ext in extensions {
            let extName = ext.projectConfig.displayName ?? (ext.url as URL).lastPathComponent
            if ForkEmbeddedExtensions.extensionPoint(of: ext) == ForkEmbeddedExtensions.widgetPoint && !ForkEmbeddedExtensions.usesWidgetKit(ext) {
                out.append(.init(level: .error, code: nil, title: "\(extName): no @main WidgetBundle or Widget",
                                 detail: "A widget extension starts from a @main type adopting WidgetBundle or Widget."))
            } else {
                out.append(.init(level: .ok, code: nil, title: "\(extName) goes in as \(bundleID).\(ForkEmbeddedExtensions.suffix(of: ext))",
                                 detail: "Same version and build as the app."))
            }
        }

        if forXcode {
            out.append(.init(level: .ok, code: "ITMS-90534", title: "Built by Xcode",
                             detail: "Xcode on Mac builds and signs it: DTXcode, DTSDKBuild, Assets.car, Metadata.appintents and the privacy report are Xcode's own."))
            if ForkXcodeOnMac.teamID.isEmpty {
                out.append(.init(level: .warning, code: nil, title: "No Team ID",
                                 detail: "Fill in Team ID (Xcode on Mac), or add the APPLE_TEAM_ID secret to the repository."))
            }
        } else {
            out.append(.init(level: .error, code: "ITMS-90534", title: "Not built by Xcode",
                             detail: "An .ipa exported by Nyxian has no DTXcode / DTSDKBuild: Nyxian does not write them, because they would claim an Xcode that did not build it. Apple asks for Xcode 26 or later: send the project with Xcode on Mac."))
        }
        return out.sorted { $0.level.rawValue < $1.level.rawValue }
    }

    /// Writes ITSAppUsesNonExemptEncryption = NO to Info-extra.plist when the app declares nothing (a YES stays); true when written
    @discardableResult
    static func ensureEncryptionExempt(_ app: NXProject) -> Bool {
        let root = app.url as URL
        guard app.projectConfig.schemeKind == .app, ForkEmbeddedExtensions.extensionPoint(of: app) == nil else { return false }
        if info(of: app)["ITSAppUsesNonExemptEncryption"] != nil { return false }
        var plist = readPlist(infoExtraURL(root))
        plist["ITSAppUsesNonExemptEncryption"] = false
        return (try? writePlist(plist, to: infoExtraURL(root))) != nil
    }

    // MARK: .ipa (the direct upload)

    static func check(ipa info: ForkASCIPAInfo) -> [ForkPreflightFinding] {
        var out: [ForkPreflightFinding] = []
        let fm = FileManager.default
        let app = info.appFolder
        let appInfo = readPlist(app.appendingPathComponent("Info.plist"))
        var bundles: [(URL, [String: Any])] = [(app, appInfo)]
        let plugIns = app.appendingPathComponent("PlugIns")
        for ext in ((try? fm.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)) ?? []) where ext.pathExtension == "appex" {
            bundles.append((ext, readPlist(ext.appendingPathComponent("Info.plist"))))
        }

        let dtKeys = ["DTXcode", "DTXcodeBuild", "DTSDKBuild", "DTPlatformBuild", "DTCompiler"]
        let missingDT = dtKeys.filter { appInfo[$0] == nil }
        if !missingDT.isEmpty {
            out.append(.init(level: .error, code: "ITMS-90534", title: "Not built by Xcode",
                             detail: "No \(missingDT.joined(separator: ", ")) in Info.plist. They say which Xcode built the app; Nyxian does not write them for a build Xcode did not make. Apple asks for Xcode 26 or later: use Xcode on Mac with the project."))
        }

        for (bundle, plist) in bundles {
            let label = bundle.lastPathComponent
            guard let exe = plist["CFBundleExecutable"] as? String, let mach = ForkMachO(url: bundle.appendingPathComponent(exe)) else {
                out.append(.init(level: .error, code: nil, title: "\(label): no executable", detail: "CFBundleExecutable is missing or not a Mach-O."))
                continue
            }
            if mach.architectures.contains(where: { $0 != "arm64" }) {
                out.append(.init(level: .error, code: "ITMS-90087", title: "\(label): \(mach.architectures.joined(separator: ", "))",
                                 detail: "The App Store takes arm64 only."))
            }
            if let sdk = mach.sdk, let major = Int(sdk.split(separator: ".").first ?? ""), major < 26 {
                out.append(.init(level: .error, code: "ITMS-90725", title: "\(label): iOS \(sdk) SDK",
                                 detail: "Apple asks for the iOS 26 SDK or later."))
            }
            let privateLibs = mach.dylibs.filter { $0.contains("/PrivateFrameworks/") }
            if !privateLibs.isEmpty {
                out.append(.init(level: .error, code: "ITMS-90338", title: "\(label): private frameworks",
                                 detail: privateLibs.joined(separator: "\n")))
            }
            // required-reason APIs seen in the binary, against its PrivacyInfo.xcprivacy
            let have = declared(readPlist(bundle.appendingPathComponent("PrivacyInfo.xcprivacy")))
            /* short names (stat, lstat) would match any text in the binary: only the longer ones count here */
            let used = reasonAPIs.filter { api in
                api.tokens.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " (")) }.filter { $0.count >= 6 }.contains { mach.contains($0) }
            }
            let missing = used.filter { have[$0.category] == nil }
            if !missing.isEmpty {
                out.append(.init(level: .error, code: "ITMS-91053", title: "\(label): required-reason APIs not declared",
                                 detail: "It uses \(missing.map { $0.what }.joined(separator: ", ")) and has no PrivacyInfo.xcprivacy entry for it (Preflight on the project adds it)."))
            }
            if bundle != app {
                if plist["CFBundleShortVersionString"] as? String != appInfo["CFBundleShortVersionString"] as? String ||
                    plist["CFBundleVersion"] as? String != appInfo["CFBundleVersion"] as? String {
                    out.append(.init(level: .warning, code: "ITMS-90473", title: "\(label): version differs from the app", detail: "An extension has the app's version and build."))
                }
                if let id = plist["CFBundleIdentifier"] as? String, !id.hasPrefix(info.bundleID + ".") {
                    out.append(.init(level: .error, code: nil, title: "\(label): \(id)", detail: "An extension's bundle ID starts with the app's (\(info.bundleID).…)."))
                }
            }
        }

        if appInfo["CFBundleIconName"] == nil || !fm.fileExists(atPath: app.appendingPathComponent("Assets.car").path) {
            out.append(.init(level: .error, code: "ITMS-90713", title: "No compiled app icon", detail: "Assets.car and CFBundleIconName: App Icon above, then Export again."))
        }
        let families = (appInfo["UIDeviceFamily"] as? [Any])?.compactMap { ($0 as? NSNumber)?.intValue } ?? []
        if families.contains(2) && (appInfo["UIRequiresFullScreen"] as? Bool) != true {
            let ipad = (appInfo["UISupportedInterfaceOrientations~ipad"] as? [String]) ?? (appInfo["UISupportedInterfaceOrientations"] as? [String]) ?? []
            if Set(ipad) != Set(allOrientations) {
                out.append(.init(level: .error, code: "ITMS-90474", title: "iPad needs all four orientations", detail: "Preflight on the project adds them."))
            }
            if appInfo["UILaunchScreen"] == nil && appInfo["UILaunchStoryboardName"] == nil {
                out.append(.init(level: .error, code: "ITMS-90475", title: "No launch screen", detail: "Preflight on the project adds an empty UILaunchScreen."))
            }
        }
        if appInfo["ITSAppUsesNonExemptEncryption"] == nil {
            out.append(.init(level: .warning, code: nil, title: "Export compliance not declared", detail: "App Store Connect will ask about encryption for this build."))
        }
        if fm.fileExists(atPath: app.appendingPathComponent("Metadata.appintents").path) {
            out.append(.init(level: .info, code: nil, title: "Metadata.appintents written by Nyxian",
                             detail: "Not by Xcode's appintentsmetadataprocessor: Apple has not seen this format from anything but Xcode. Xcode on Mac writes its own."))
        }
        if !appInfo.keys.filter({ $0.hasPrefix("NX") }).isEmpty {
            out.append(.init(level: .info, code: nil, title: "Nyxian keys in Info.plist", detail: "\(appInfo.keys.filter { $0.hasPrefix("NX") }.sorted().joined(separator: ", ")): harmless, the App Store ignores them."))
        }
        if out.allSatisfy({ $0.level != .error }) {
            out.append(.init(level: .ok, code: nil, title: "Nothing blocking found", detail: "Apple runs more checks when it processes the build."))
        }
        return out.sorted { $0.level.rawValue < $1.level.rawValue }
    }

    /// The capabilities on for a bundle ID at Apple (ICLOUD, PUSH_NOTIFICATIONS, APP_GROUPS…); nil when it is not registered
    static func capabilities(of identifier: String) async throws -> Set<String>? {
        let q = identifier.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? identifier
        let json = try await ForkASCAPI.request("GET", "/v1/bundleIds?filter[identifier]=\(q)&include=bundleIdCapabilities&fields[bundleIds]=identifier&fields[bundleIdCapabilities]=capabilityType&limit=10")
        guard let item = (json["data"] as? [[String: Any]])?.first(where: { (($0["attributes"] as? [String: Any])?["identifier"] as? String) == identifier }) else { return nil }
        let related = (((item["relationships"] as? [String: Any])?["bundleIdCapabilities"] as? [String: Any])?["data"] as? [[String: Any]]) ?? []
        let ids = Set(related.compactMap { $0["id"] as? String })
        var out = Set<String>()
        for inc in json["included"] as? [[String: Any]] ?? [] where ids.contains(inc["id"] as? String ?? "") {
            if let t = (inc["attributes"] as? [String: Any])?["capabilityType"] as? String { out.insert(t) }
        }
        return out
    }

    // MARK: fixes

    static func apply(_ fix: ForkPreflightFix) throws {
        switch fix {
        case .infoExtra(let project, let keys, _):
            var plist = readPlist(infoExtraURL(project))
            for (k, v) in keys { plist[k] = v }
            try writePlist(plist, to: infoExtraURL(project))
        case .encryptionExempt(let project):
            var plist = readPlist(infoExtraURL(project))
            plist["ITSAppUsesNonExemptEncryption"] = false
            try writePlist(plist, to: infoExtraURL(project))
        case .privacyManifest(let project, let categories):
            let url = privacyManifests(in: project).first ?? project.appendingPathComponent("Resources/PrivacyInfo.xcprivacy")
            var plist = readPlist(url)
            var types = plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
            for (category, reasons) in categories.sorted(by: { $0.key < $1.key }) {
                if let i = types.firstIndex(where: { $0["NSPrivacyAccessedAPIType"] as? String == category }) {
                    var existing = types[i]["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? []
                    for r in reasons where !existing.contains(r) { existing.append(r) }
                    types[i]["NSPrivacyAccessedAPITypeReasons"] = existing
                } else {
                    types.append(["NSPrivacyAccessedAPIType": category, "NSPrivacyAccessedAPITypeReasons": reasons])
                }
            }
            plist["NSPrivacyAccessedAPITypes"] = types
            if plist["NSPrivacyTracking"] == nil { plist["NSPrivacyTracking"] = false }
            if plist["NSPrivacyTrackingDomains"] == nil { plist["NSPrivacyTrackingDomains"] = [String]() }
            if plist["NSPrivacyCollectedDataTypes"] == nil { plist["NSPrivacyCollectedDataTypes"] = [[String: Any]]() }
            try writePlist(plist, to: url)
        case .appRecord, .iCloudContainer:
            break   // ForkPreflightViewController does these (pasteboard, web page)
        case .build(let project, let value):
            let url = project.appendingPathComponent("Config/Project.plist")
            var plist = readPlist(url)
            /* the version falls back to the build: keep it as it is */
            if plist["NXBundleShortVersion"] == nil { plist["NXBundleShortVersion"] = plist["NXBundleVersion"] as? String ?? "1.0" }
            plist["NXBundleVersion"] = value
            try writePlist(plist, to: url)
        }
    }
}

// MARK: - Mach-O (architectures, SDK, libraries, strings)

struct ForkMachO {
    let architectures: [String]
    let sdk: String?
    let dylibs: [String]
    /// The entitlements signed into it (the 0xFADE7171 blob of its code signature)
    let entitlements: [String: Any]
    private let data: Data

    init?(url: URL) {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe), data.count > 32 else { return nil }
        self.data = data
        func u32(_ o: Int, big: Bool = false) -> UInt32 {
            guard o + 4 <= data.count else { return 0 }
            let v = data.subdata(in: o..<o + 4).withUnsafeBytes { $0.load(as: UInt32.self) }
            return big ? UInt32(bigEndian: v) : v
        }
        var slices: [(Int, UInt32)] = []
        let magic = u32(0, big: true)
        if magic == 0xCAFEBABE {
            let n = Int(u32(4, big: true))
            for i in 0..<min(n, 8) {
                let base = 8 + i * 20
                slices.append((Int(u32(base + 8, big: true)), u32(base, big: true)))
            }
        } else {
            slices.append((0, u32(4)))
        }
        func archName(_ cpu: UInt32) -> String {
            switch cpu { case 0x0100000C: return "arm64"; case 0x01000007: return "x86_64"; case 12: return "armv7"; default: return String(format: "cpu 0x%x", cpu) }
        }
        architectures = slices.map { archName($0.1) }
        guard let arm = slices.first(where: { $0.1 == 0x0100000C }) ?? slices.first, u32(arm.0) == 0xFEEDFACF else { return nil }
        let start = arm.0
        let ncmds = Int(u32(start + 16))
        var offset = start + 32
        var libs: [String] = []
        var sdkText: String?
        var signature: (Int, Int)?
        for _ in 0..<min(ncmds, 512) {
            let cmd = u32(offset), size = Int(u32(offset + 4))
            guard size > 0, offset + size <= data.count else { break }
            if [0xC, 0x80000018, 0x8000001F, 0x20].contains(cmd) {
                let nameOffset = Int(u32(offset + 8))
                if nameOffset < size {
                    let raw = data.subdata(in: offset + nameOffset..<offset + size)
                    libs.append(String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self))
                }
            } else if cmd == 0x32 {   // LC_BUILD_VERSION
                let v = u32(offset + 16)
                sdkText = "\(v >> 16).\((v >> 8) & 0xFF)"
            } else if cmd == 0x1D {   // LC_CODE_SIGNATURE
                signature = (start + Int(u32(offset + 8)), Int(u32(offset + 12)))
            } else if cmd == 0x25 && sdkText == nil {   // LC_VERSION_MIN_IPHONEOS
                let v = u32(offset + 12)
                sdkText = "\(v >> 16).\((v >> 8) & 0xFF)"
            }
            offset += size
        }
        dylibs = libs
        sdk = sdkText
        var ents: [String: Any] = [:]
        if let sig = signature, sig.0 + 12 <= data.count, u32(sig.0, big: true) == 0xFADE0CC0 {
            let (sigStart, sigSize) = sig
            let count = Int(u32(sigStart + 8, big: true))
            for i in 0..<min(count, 32) {
                let entry = sigStart + 12 + i * 8
                let blob = sigStart + Int(u32(entry + 4, big: true))
                guard blob + 8 <= min(data.count, sigStart + sigSize), u32(blob, big: true) == 0xFADE7171 else { continue }
                let length = Int(u32(blob + 4, big: true))
                guard length > 8, blob + length <= data.count else { continue }
                if let p = (try? PropertyListSerialization.propertyList(from: data.subdata(in: blob + 8..<blob + length), format: nil)) as? [String: Any] {
                    ents = p
                }
                break
            }
        }
        entitlements = ents
    }

    func contains(_ text: String) -> Bool { data.range(of: Data(text.utf8)) != nil }
}

// MARK: - Xcode on Mac

enum ForkXcodeOnMac {
    static let workflow = "appstore-xcode.yml"
    static let release = "appstore-requests"
    static let workflowRepository = "doctoralvarez/Nyxian"
    static let ref = "mejoras-editor-ipad"
    static var privateRepository: String { ForkAboutViewController.backupRepository }

    static let teamKey = "fork.asc.teamID"
    static var teamID: String {
        get {
            if let t = UserDefaults.standard.string(forKey: teamKey), !t.isEmpty { return t }
            return ForkASCProfile.all().map { $0.teamID }.first { !$0.isEmpty } ?? ""
        }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(), forKey: teamKey) }
    }

    enum Mode: String { case upload, check }

    struct Result {
        let ok: Bool
        let stage: String
        let xcode: String
        let issues: [String]
        let log: URL?
        /// Xcode's own result lines: ** ARCHIVE SUCCEEDED **, ** EXPORT FAILED **, Upload succeeded…
        var summary: [String] = []
    }

    /// The app projects that can go to the App Store (not the extensions)
    static func apps() -> [NXProject] {
        let fm = FileManager.default
        let items = (try? fm.contentsOfDirectory(at: ForkEmbeddedExtensions.projectsURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return items.compactMap { url -> NXProject? in
            guard fm.fileExists(atPath: url.appendingPathComponent("Config/Project.plist").path),
                  let p = NXProject(url: url), p.projectConfig.schemeKind == .app,
                  ForkEmbeddedExtensions.extensionPoint(of: p) == nil else { return nil }
            return p
        }.sorted { ($0.projectConfig.displayName ?? "") < ($1.projectConfig.displayName ?? "") }
    }

    // MARK: GitHub

    private static func github(_ urlText: String, method: String = "GET", body: Data? = nil, contentType: String = "application/json", accept: String = "application/vnd.github+json") async throws -> (Data, Int) {
        guard let token = ForkWheelBuilder.token else {
            throw ForkASCError.message("Add your GitHub token in Settings › Toolchain › iOS Builds. It needs \"Contents: Read and write\" on \(privateRepository) and \"Actions: Read and write\" on \(workflowRepository).")
        }
        guard let url = URL(string: urlText) else { throw ForkASCError.message("Bad URL") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 300
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(accept, forHTTPHeaderField: "Accept")
        req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if let body { req.httpBody = body; req.setValue(contentType, forHTTPHeaderField: "Content-Type") }
        let (data, response) = try await URLSession.shared.data(for: req)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private static func json(_ data: Data) -> Any? { try? JSONSerialization.jsonObject(with: data) }

    private static func failure(_ status: Int, _ data: Data, _ what: String) -> ForkASCError {
        var text = "\(what) (GitHub \(status))"
        if status == 401 { text += ": the token is not valid or expired." }
        if status == 403 || status == 404 { text += ": the token needs \"Contents: Read and write\" on \(privateRepository) and \"Actions: Read and write\" on \(workflowRepository)." }
        if let m = (json(data) as? [String: Any])?["message"] as? String { text += "\n\(m)" }
        return ForkASCError.message(text)
    }

    private static func releaseID() async throws -> Int {
        let api = "https://api.github.com/repos/\(privateRepository)/releases"
        let (data, status) = try await github("\(api)/tags/\(release)")
        if status == 200, let id = (json(data) as? [String: Any])?["id"] as? Int { return id }
        let body = try JSONSerialization.data(withJSONObject: [
            "tag_name": release, "name": "App Store requests", "prerelease": true,
            "body": "Temporary files of Nyxian's Settings › App Store Connect › Xcode on Mac: <request>.zip (the projects) goes up, the App Store (Xcode) workflow answers <request>-result.json and <request>-log.txt. Private.",
        ])
        let (created, createdStatus) = try await github(api, method: "POST", body: body)
        guard createdStatus == 201, let id = (json(created) as? [String: Any])?["id"] as? Int else { throw failure(createdStatus, created, "Could not create the \(release) release") }
        return id
    }

    // MARK: request

    /// Only what JSON holds (an Info.plist can have dates or data, which JSONSerialization does not take)
    static func jsonSafe(_ value: Any) -> Any? {
        switch value {
        case let s as String: return s
        case let n as NSNumber: return n
        case let a as [Any]: return a.compactMap { jsonSafe($0) }
        case let d as [String: Any]:
            var out: [String: Any] = [:]
            for (k, v) in d { if let safe = jsonSafe(v) { out[k] = safe } }
            return out
        case let d as Date: return ISO8601DateFormatter().string(from: d)
        default: return nil
        }
    }

    static func manifestEntry(_ p: NXProject, folder: String) -> [String: Any] {
        let (version, build) = ForkPreflight.versions(p)
        var entry: [String: Any] = [
            "folder": folder,
            "name": p.projectConfig.displayName ?? folder,
            "executable": p.projectConfig.executable ?? folder,
            "bundleID": p.projectConfig.bundleid ?? "",
            "version": version,
            "build": build,
            "deploymentTarget": p.projectConfig.deploymentTarget ?? "17.0",
            "info": jsonSafe(ForkPreflight.info(of: p)) ?? [:],
            "entitlements": jsonSafe(ForkAppEntitlements.read(p)) ?? [:],
            "swiftFlags": p.projectConfig.swiftFlags ?? [],
            "linkerFlags": p.projectConfig.linkerFlags ?? [],
        ]
        if let families = (ForkPreflight.info(of: p)["UIDeviceFamily"] as? [Any])?.compactMap({ ($0 as? NSNumber)?.intValue }) {
            entry["deviceFamily"] = families
        }
        return entry
    }

    private static func copyProject(_ from: URL, to: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: to, withIntermediateDirectories: true)
        for url in ForkPreflight.allFiles(in: from) {
            let rel = ProjectFileIndex.relativePath(url, root: from)
            if rel.hasPrefix("Config/AssetCatalog/") || rel.split(separator: "/").contains(where: { $0.hasPrefix(".") }) { continue }
            let dest = to.appendingPathComponent(rel)
            try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
            if url.pathExtension == "swift", let live = LiveEditorRegistry.editor(forPath: url.path)?.textView.text {
                try Data(live.utf8).write(to: dest)
            } else {
                try fm.copyItem(at: url, to: dest)
            }
        }
    }

    /// 1.6.0: an upload sent to Xcode whose answer was not read yet (it survives closing / updating Nyxian)
    struct Pending: Codable {
        let request: String
        let releaseID: Int
        let name: String
        let appFolder: String
        let bundleID: String
        let version: String
        let build: String
        let mode: String
        let started: Date
        var notes: [String]
        /* 1.7.0: the last progress read (kept while the Mac replaces the status file) */
        var lastStatus: String? = nil
    }
    private static let pendingKey = "fork.xcode.pending"
    /* 1.14.0: every upload on its way, oldest first */
    private static let pendingsKey = "fork.xcode.pendings"
    private static let lock = NSLock()

    static var pendings: [Pending] {
        get {
            lock.lock(); defer { lock.unlock() }
            var list: [Pending] = []
            if let data = UserDefaults.standard.data(forKey: pendingsKey), let l = try? JSONDecoder().decode([Pending].self, from: data) { list = l }
            /* 1.14.0: the single upload remembered by 1.6.0 – 1.13.0 moves into the list */
            if let data = UserDefaults.standard.data(forKey: pendingKey) {
                if let one = try? JSONDecoder().decode(Pending.self, from: data), !list.contains(where: { $0.request == one.request }) { list.append(one) }
                UserDefaults.standard.removeObject(forKey: pendingKey)
                if let d = try? JSONEncoder().encode(list) { UserDefaults.standard.set(d, forKey: pendingsKey) }
            }
            return list
        }
        set {
            lock.lock(); defer { lock.unlock() }
            if newValue.isEmpty { UserDefaults.standard.removeObject(forKey: pendingsKey) }
            else if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: pendingsKey) }
        }
    }

    /// The newest upload on its way (what 1.13.0 called pending)
    static var pending: Pending? { pendings.last }
    /// 1.14.0: the upload of this app on its way, if any
    static func pending(for bundleID: String) -> Pending? {
        bundleID.isEmpty ? nil : pendings.last(where: { $0.bundleID == bundleID })
    }
    static func pending(request: String) -> Pending? { pendings.first(where: { $0.request == request }) }
    static func savePending(_ job: Pending) {
        var list = pendings
        if let i = list.firstIndex(where: { $0.request == job.request }) { list[i] = job } else { list.append(job) }
        pendings = list
        changed()
    }
    static func removePending(_ request: String) {
        pendings = pendings.filter { $0.request != request }
        changed()
    }

    /* 1.14.0: progress shared by every window (request → last text), uploads that ended here, who follows which */
    nonisolated(unsafe) static var live: [String: String] = [:]
    struct Finished { let request: String; let name: String; let text: String; let ok: Bool; let date: Date }
    nonisolated(unsafe) static var finished: [Finished] = []
    nonisolated(unsafe) private static var followers: Set<String> = []
    static let changedNotification = Notification.Name("ForkXcodeUploadsChanged")

    static func changed() {
        DispatchQueue.main.async { NotificationCenter.default.post(name: changedNotification, object: nil) }
    }
    static func note(_ request: String, _ text: String) {
        DispatchQueue.main.async {
            live[request] = text
            NotificationCenter.default.post(name: changedNotification, object: nil)
        }
    }
    static func ended(_ job: Pending, _ text: String, ok: Bool) {
        DispatchQueue.main.async {
            live[job.request] = nil
            finished.removeAll { $0.request == job.request }
            finished.insert(Finished(request: job.request, name: "\(job.name) \(job.version) (\(job.build))", text: text, ok: ok, date: Date()), at: 0)
            if finished.count > 6 { finished.removeLast(finished.count - 6) }
            NotificationCenter.default.post(name: changedNotification, object: nil)
        }
    }
    static func isFollowed(_ request: String) -> Bool { lock.lock(); defer { lock.unlock() }; return followers.contains(request) }
    private static func follow(_ request: String, _ on: Bool) {
        lock.lock(); defer { lock.unlock() }
        if on { followers.insert(request) } else { followers.remove(request) }
    }

    /// Sends the app (and the extensions its Export embeds) to Xcode on the Mac and waits for its answer
    static func send(_ app: NXProject, mode: Mode, progress: @escaping (String) -> Void) async throws -> Result {
        let fm = FileManager.default
        let request = UUID().uuidString
        let work = ForkASCPipeline.workRoot().appendingPathComponent("xcode-\(request)", isDirectory: true)
        let staging = work.appendingPathComponent("request", isDirectory: true)
        defer { try? fm.removeItem(at: staging) }
        progress("Packing the projects…")
        ForkPreflight.ensureEncryptionExempt(app)
        let appFolder = (app.url as URL).lastPathComponent
        try copyProject(app.url as URL, to: staging.appendingPathComponent(appFolder))
        var extensions: [[String: Any]] = []
        let appEntry = manifestEntry(app, folder: appFolder)
        for ext in ForkEmbeddedExtensions.embedded(in: app) {
            let folder = (ext.url as URL).lastPathComponent
            try copyProject(ext.url as URL, to: staging.appendingPathComponent(folder))
            var entry = manifestEntry(ext, folder: folder)
            entry["bundleID"] = "\(app.projectConfig.bundleid ?? "").\(ForkEmbeddedExtensions.suffix(of: ext))"
            entry["point"] = ForkEmbeddedExtensions.extensionPoint(of: ext) ?? ForkEmbeddedExtensions.widgetPoint
            /* an extension shares the app's App Groups, as Export gives them */
            var ent = entry["entitlements"] as? [String: Any] ?? [:]
            let appEnt = appEntry["entitlements"] as? [String: Any] ?? [:]
            if let groups = appEnt["com.apple.security.application-groups"] {
                ent["com.apple.security.application-groups"] = groups
            }
            /* 1.1.0: a widget's iCloud is its app's container (iCloud.<app ID>), not one of its own */
            if ent["com.apple.developer.icloud-container-identifiers"] != nil {
                let containers = appEnt["com.apple.developer.icloud-container-identifiers"] as? [String] ?? ["iCloud.\(app.projectConfig.bundleid ?? "")"]
                ent["com.apple.developer.icloud-container-identifiers"] = containers
                if ent["com.apple.developer.ubiquity-container-identifiers"] != nil { ent["com.apple.developer.ubiquity-container-identifiers"] = containers }
            }
            entry["entitlements"] = ent
            extensions.append(entry)
        }
        /* 1.1.0: iCloud, Push and App Groups on at Apple, only for the bundles that ask for them */
        var notes: [String] = []
        if mode == .upload && ForkASCAccount.isConfigured {
            let exts = extensions.map { (id: $0["bundleID"] as? String ?? "", name: $0["name"] as? String ?? "", entitlements: $0["entitlements"] as? [String: Any] ?? [:]) }
            notes = await ForkASCProvisioning.prepareForXcode(app: app, appEntitlements: appEntry["entitlements"] as? [String: Any] ?? [:], extensions: exts, progress: progress)
        }
        let manifest: [String: Any] = ["format": 1, "teamID": teamID, "app": appEntry, "extensions": extensions]
        guard JSONSerialization.isValidJSONObject(manifest) else { throw ForkASCError.message("The project's settings could not be written as JSON.") }
        let manifestData = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys])
        try manifestData.write(to: staging.appendingPathComponent("manifest.json"))
        let zip = work.appendingPathComponent("\(request).zip")
        guard zipDirectoryAtPath(staging.path, zip.path, false), let zipData = try? Data(contentsOf: zip) else {
            throw ForkASCError.message("Could not pack the projects.")
        }

        progress("Sending to the private repository…")
        let releaseID = try await releaseID()
        let (upData, upStatus) = try await github("https://uploads.github.com/repos/\(privateRepository)/releases/\(releaseID)/assets?name=\(request).zip",
                                                 method: "POST", body: zipData, contentType: "application/zip")
        guard upStatus == 201 else { throw failure(upStatus, upData, "Could not upload the projects") }
        try? fm.removeItem(at: zip)

        progress("Starting Xcode on the Mac…")
        /* 1.13.0: the app's name goes in the run's name ("App Store (Xcode) <request> · <app>") */
        let appName: String = String((app.projectConfig.displayName ?? appFolder).filter { $0 != "\n" }.prefix(60))
        let body = try JSONSerialization.data(withJSONObject: ["ref": ref, "inputs": ["request": request, "mode": mode.rawValue, "app": appName]])
        let (d, st) = try await github("https://api.github.com/repos/\(workflowRepository)/actions/workflows/\(workflow)/dispatches", method: "POST", body: body)
        guard st == 204 else { throw failure(st, d, "Could not start the App Store (Xcode) workflow") }

        /* 1.6.0: remembered until its answer is read */
        let (version, build) = ForkPreflight.versions(app)
        let job = Pending(request: request, releaseID: releaseID,
                          name: app.projectConfig.displayName ?? appFolder, appFolder: appFolder,
                          bundleID: app.projectConfig.bundleid ?? "", version: version, build: build,
                          mode: mode.rawValue, started: Date(), notes: notes)
        savePending(job)
        remember(job)
        return try await wait(for: job, progress: progress)
    }

    /// 1.12.0: one App Store (Xcode) run as the window lists it
    struct RecentUpload {
        let app: String
        let result: String      /* running, ok, failed, cut, cancelled, queued */
        let step: String
        let stepIndex: Int
        let stepTotal: Int
        let started: Date?
        let ended: Date?
        let url: URL?
    }

    private static let historyKey = "fork.xcode.history"

    /// 1.12.0: the app, version and build of each upload sent, by request (the run's title only has the request)
    static func remember(_ job: Pending) {
        var all = UserDefaults.standard.dictionary(forKey: historyKey) as? [String: String] ?? [:]
        all[job.request] = "\(job.name) \(job.version) (\(job.build))"
        if all.count > 40 { for k in all.keys.sorted().prefix(all.count - 40) { all[k] = nil } }
        UserDefaults.standard.set(all, forKey: historyKey)
    }

    /// 1.12.0: the last 3 App Store (Xcode) runs, newest first
    static func recentUploads() async -> [RecentUpload] {
        guard let r = try? await github("https://api.github.com/repos/\(workflowRepository)/actions/workflows/\(workflow)/runs?per_page=3"),
              r.1 == 200, let runs = (json(r.0) as? [String: Any])?["workflow_runs"] as? [[String: Any]] else { return [] }
        let names = UserDefaults.standard.dictionary(forKey: historyKey) as? [String: String] ?? [:]
        let iso = ISO8601DateFormatter()
        var out: [RecentUpload] = []
        for run in runs.prefix(3) {
            let title = run["display_title"] as? String ?? ""
            /* "App Store (Xcode) <request>" or (1.13.0) "App Store (Xcode) <request> · <app>" */
            let parts = title.replacingOccurrences(of: "App Store (Xcode) ", with: "").components(separatedBy: " · ")
            let request = parts.first?.trimmingCharacters(in: .whitespaces) ?? ""
            let fromTitle = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : ""
            let app = names[request] ?? (!fromTitle.isEmpty ? fromTitle : (pending(request: request)?.name ?? ""))
            let status = run["status"] as? String ?? ""
            let conclusion = run["conclusion"] as? String ?? ""
            var steps: [[String: Any]] = []
            var jobStarted: Date?
            var jobEnded: Date?
            if let id = run["id"] as? Int,
               let jr = try? await github("https://api.github.com/repos/\(workflowRepository)/actions/runs/\(id)/jobs?per_page=10"), jr.1 == 200,
               let jobs = (json(jr.0) as? [String: Any])?["jobs"] as? [[String: Any]] {
                /* the job on a Mac (the other one only picks the Mac) */
                let job = jobs.first(where: { ($0["runner_name"] as? String ?? "").isEmpty == false && ($0["name"] as? String ?? "") != "Pick the Mac" }) ?? jobs.last
                steps = (job?["steps"] as? [[String: Any]] ?? []).filter {
                    let n = $0["name"] as? String ?? ""
                    return !(n.hasPrefix("Set up job") || n.hasPrefix("Complete job") || n.hasPrefix("Post "))
                }
                jobStarted = (job?["started_at"] as? String).flatMap { iso.date(from: $0) }
                jobEnded = (job?["completed_at"] as? String).flatMap { iso.date(from: $0) }
            }
            let result: String
            if status == "queued" || status == "waiting" || status == "pending" { result = "queued" }
            else if status != "completed" { result = "running" }
            else if conclusion == "success" { result = "ok" }
            else if steps.contains(where: { ($0["conclusion"] as? String) == "failure" }) { result = "failed" }
            else if steps.contains(where: { ($0["status"] as? String) == "in_progress" }) { result = "cut" }
            else if conclusion == "cancelled" { result = "cancelled" }
            else { result = "failed" }
            var step: [String: Any]?
            if result == "failed" { step = steps.first(where: { ($0["conclusion"] as? String) == "failure" }) }
            if step == nil, result == "cut" || result == "running" { step = steps.last(where: { ($0["status"] as? String) == "in_progress" }) }
            if step == nil { step = steps.last(where: { ($0["status"] as? String) == "completed" && ($0["conclusion"] as? String) != "skipped" }) }
            let index = step.flatMap { s in steps.firstIndex(where: { ($0["number"] as? Int) == (s["number"] as? Int) }) }.map { $0 + 1 } ?? 0
            let started = jobStarted ?? (run["run_started_at"] as? String).flatMap { iso.date(from: $0) }
            out.append(RecentUpload(app: app, result: result, step: step?["name"] as? String ?? "",
                                    stepIndex: index, stepTotal: steps.count, started: started,
                                    ended: status == "completed" ? (jobEnded ?? (run["updated_at"] as? String).flatMap { iso.date(from: $0) }) : nil,
                                    url: (run["html_url"] as? String).flatMap { URL(string: $0) }))
        }
        return out
    }

    /// 1.6.0: follows an upload already sent (now, or before Nyxian was closed) until Xcode's answer
    static func wait(for job: Pending, progress: @escaping (String) -> Void) async throws -> Result {
        let request = job.request
        let releaseID = job.releaseID
        let appFolder = job.appFolder
        let notes = job.notes
        /* the answer: <request>-result.json on the same private release */
        let deadline = job.started.addingTimeInterval(75 * 60)
        let started = job.started
        var lastStatus: String? = job.lastStatus
        /* 1.14.0: every window sees this upload's progress */
        let report: (String) -> Void = { text in note(request, text); progress(text) }
        report(lastStatus ?? "Waiting for a Mac… your Mac if it is on, GitHub's otherwise.")
        cancelled.remove(request)
        follow(request, true)
        defer { follow(request, false) }
        var first = true
        /* 1.8.1: always looks at least once, so an answer that came while Nyxian was closed is read even after 75 min */
        while first || Date() < deadline {
            /* 1.6.0: at once the first time (Refresh State), then every 15 s (1.7.0: stops at once if cancelled) */
            if !first {
                for _ in 0..<15 {
                    if cancelled.contains(request) { break }
                    try await Task.sleep(nanoseconds: 1_000_000_000)
                }
            }
            /* 1.14.0: another window already read this upload's answer */
            if !first, pending(request: request) == nil, let f = finished.first(where: { $0.request == request }) {
                throw ForkASCError.message(f.text)
            }
            first = false
            if cancelled.contains(request) {
                cancelled.remove(request)
                throw ForkASCError.message("Upload cancelled. Turn on your Mac (or wait) and send it again.")
            }
            let minutes = Int(Date().timeIntervalSince(started) / 60)
            let (ad, ast) = try await github("https://api.github.com/repos/\(privateRepository)/releases/\(releaseID)/assets?per_page=100")
            guard ast == 200, let assets = json(ad) as? [[String: Any]] else { continue }
            /* 1.5.0: where and how far Xcode is (<request>-status.json) */
            if let statusAsset = assets.first(where: { ($0["name"] as? String) == "\(request)-status.json" }),
               let statusID = statusAsset["id"] as? Int {
                let (sd, sst) = try await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(statusID)", accept: "application/octet-stream")
                if sst == 200, let status = json(sd) as? [String: Any] {
                    let text = describe(status, minutes: minutes)
                    report(text)
                    lastStatus = text
                    if var p = pending(request: request) { p.lastStatus = text; savePending(p) }
                } else if let lastStatus {
                    report(lastStatus)
                }
            } else if let lastStatus {
                /* 1.7.0: the Mac is replacing the status file: keep what was shown */
                report(lastStatus)
            } else {
                report("Waiting for a Mac (\(minutes) min)… your Mac if it is on, GitHub's otherwise.")
            }
            guard let resultAsset = assets.first(where: { ($0["name"] as? String) == "\(request)-result.json" }),
                  let resultID = resultAsset["id"] as? Int else { continue }
            let (rd, rst) = try await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(resultID)", accept: "application/octet-stream")
            guard rst == 200, let result = json(rd) as? [String: Any] else { throw ForkASCError.message("Could not read the answer from the Mac (GitHub \(rst)).") }
            var logURL: URL?
            if let logAsset = assets.first(where: { ($0["name"] as? String) == "\(request)-log.txt" }), let logID = logAsset["id"] as? Int {
                let (ld, lst) = try await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(logID)", accept: "application/octet-stream")
                if lst == 200 {
                    /* Documents is what Files shows (On My iPad › Nyxian) */
                    let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("AppStoreConnect", isDirectory: true)
                    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    /* 1.2.1: named after the app (Xcode-Fix AH-log.txt), not its project folder's ID */
                    let appName = job.name
                        .components(separatedBy: CharacterSet(charactersIn: "/\\:?*\"<>|")).joined(separator: "-")
                    let url = folder.appendingPathComponent("Xcode-\(appName.isEmpty ? appFolder : appName)-log.txt")
                    try? ld.write(to: url)
                    logURL = url
                }
                _ = try? await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(logID)", method: "DELETE")
            }
            _ = try? await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(resultID)", method: "DELETE")
            if let statusAsset = assets.first(where: { ($0["name"] as? String) == "\(request)-status.json" }), let statusID = statusAsset["id"] as? Int {
                _ = try? await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(statusID)", method: "DELETE")
            }
            removePending(request)
            let ok = result["ok"] as? Bool ?? false
            let summary = (result["summary"] as? [String] ?? []).joined(separator: " · ")
            ended(job, ok ? "✅ " + (summary.isEmpty ? "Uploaded by Xcode" : summary) : "❌ " + (summary.isEmpty ? "Xcode stopped (\(result["stage"] as? String ?? ""))" : summary), ok: ok)
            return Result(ok: ok,
                          stage: result["stage"] as? String ?? "",
                          xcode: result["xcode"] as? String ?? "",
                          issues: notes + (result["issues"] as? [String] ?? []),
                          log: logURL,
                          summary: result["summary"] as? [String] ?? [])
        }
        removePending(request)
        ended(job, "❌ No answer from the Mac in 75 minutes", ok: false)
        throw ForkASCError.message("No answer from the Mac in 75 minutes: see the App Store (Xcode) workflow on GitHub.")
    }

    /// 1.7.0: uploads whose following must stop (Cancel this upload)
    nonisolated(unsafe) static var cancelled: Set<String> = []

    /// 1.7.0: cancels this upload's App Store (Xcode) run on GitHub and cleans its files; returns what happened
    static func cancel(_ job: Pending) async -> String {
        var said: [String] = []
        do {
            let (d, st) = try await github("https://api.github.com/repos/\(workflowRepository)/actions/workflows/\(workflow)/runs?per_page=30")
            let runs = (json(d) as? [String: Any])?["workflow_runs"] as? [[String: Any]] ?? []
            if st == 200, let run = runs.first(where: { ($0["display_title"] as? String ?? "").contains(job.request) || ($0["name"] as? String ?? "").contains(job.request) }),
               let id = run["id"] as? Int {
                let state = run["status"] as? String ?? ""
                if state == "completed" {
                    said.append("The run had already finished.")
                } else {
                    let (_, cst) = try await github("https://api.github.com/repos/\(workflowRepository)/actions/runs/\(id)/cancel", method: "POST", body: Data("{}".utf8))
                    said.append(cst == 202 ? "Cancelled on GitHub." : "GitHub did not cancel it (\(cst)); cancel it in Actions › App Store (Xcode).")
                }
            } else if st == 200 {
                said.append("Its run was not found on GitHub (it may be an older upload); stopped following it.")
            } else {
                said.append("GitHub could not be asked (\(st)); stopped following it.")
            }
        } catch {
            said.append("GitHub could not be reached; stopped following it.")
        }
        /* its files on the private release */
        if let r = try? await github("https://api.github.com/repos/\(privateRepository)/releases/\(job.releaseID)/assets?per_page=100"),
           r.1 == 200, let assets = json(r.0) as? [[String: Any]] {
            for a in assets where (a["name"] as? String ?? "").hasPrefix(job.request) {
                if let id = a["id"] as? Int {
                    _ = try? await github("https://api.github.com/repos/\(privateRepository)/releases/assets/\(id)", method: "DELETE")
                }
            }
        }
        cancelled.insert(job.request)
        removePending(job.request)
        ended(job, "⏹ Cancelled", ok: false)
        return said.joined(separator: " ")
    }

    /// 1.5.0: "Your Mac “Name” (self-hosted)" / "GitHub's Mac", the step and a bar with the percentage
    static func describe(_ status: [String: Any], minutes: Int) -> String {
        let selfHosted = status["selfHosted"] as? Bool ?? false
        let machine = (status["machine"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        let runner = (status["runner"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        let name = machine.isEmpty ? runner : machine
        let mac: String
        if selfHosted {
            mac = "🖥 Your Mac" + (name.isEmpty ? "" : " “\(name)”") + " (self-hosted)"
        } else {
            mac = "☁️ GitHub's Mac" + (runner.isEmpty ? "" : " (\(runner))")
        }
        let stages = ["queued": "Waiting", "projects": "Getting the projects", "project": "Xcode project",
                      "archive": "Building (archive)", "signing": "Signing", "upload": "Upload to App Store Connect"]
        let stage = stages[status["stage"] as? String ?? ""] ?? (status["stage"] as? String ?? "")
        let text = status["text"] as? String ?? ""
        let percent = max(0, min(100, (status["percent"] as? NSNumber)?.intValue ?? 0))
        let filled = percent / 10
        let bar = String(repeating: "▓", count: filled) + String(repeating: "░", count: 10 - filled)
        var elapsed = minutes
        if let start = (status["started"] as? NSNumber)?.doubleValue, start > 0 {
            elapsed = max(0, Int((Date().timeIntervalSince1970 - start) / 60))
        }
        return "\(mac)\n\(stage): \(text)\n\(bar) ≈\(percent)% · \(elapsed) min"
    }

    /// The build in App Store Connect after an upload: PROCESSING, VALID, INVALID…
    static func processingState(bundleID: String, version: String, build: String) async throws -> String? {
        guard let app = try await ForkASCAPI.app(bundleID: bundleID) else { return nil }
        let v = version.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? version
        let b = build.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? build
        let json = try await ForkASCAPI.request("GET", "/v1/builds?filter[app]=\(app.id)&filter[preReleaseVersion.version]=\(v)&filter[version]=\(b)&fields[builds]=processingState,version")
        return ((json["data"] as? [[String: Any]])?.first?["attributes"] as? [String: Any])?["processingState"] as? String
    }
}

// MARK: - TestFlight

/// Internal group "Yo" with automatic distribution and you in it: each new build reaches TestFlight by itself
// MARK: - 1.11.0: version and build numbers kept right by themselves

/// Remembers every upload of each app (version, build, how it went) and, before
/// a new upload, moves the build (and, when Apple closed the version, the
/// version) past what App Store Connect and earlier uploads already used.
enum ForkBuildNumbers {
    struct Entry: Codable {
        var version: String
        var build: String
        var date: Date
        /// nil: uploaded; "build": Apple had that build; "version": Apple closed that version; else another error
        var problem: String?
    }

    private static func key(_ bundleID: String) -> String { "fork.uploads." + bundleID }

    static func history(_ bundleID: String) -> [Entry] {
        guard let data = UserDefaults.standard.data(forKey: key(bundleID)) else { return [] }
        return (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
    }

    static func record(bundleID: String, version: String, build: String, problem: String?) {
        guard !bundleID.isEmpty else { return }
        var h = history(bundleID)
        h.append(Entry(version: version, build: build, date: Date(), problem: problem))
        if h.count > 40 { h.removeFirst(h.count - 40) }
        if let data = try? JSONEncoder().encode(h) { UserDefaults.standard.set(data, forKey: key(bundleID)) }
    }

    static func lastSuccess(_ bundleID: String) -> Entry? { history(bundleID).last { $0.problem == nil } }
    static func lastFailure(_ bundleID: String) -> Entry? { history(bundleID).last { $0.problem != nil } }

    /// What Xcode's log says went wrong with the numbers: "build", "version" or nil
    static func problem(in text: String) -> String? {
        let t = text.lowercased()
        if t.contains("itms-90062") || t.contains("itms-90186") || t.contains("is closed for new build")
            || t.contains("higher version than that of the previously approved") || t.contains("train version") {
            return "version"
        }
        if t.contains("itms-90189") || t.contains("redundant binary upload") || t.contains("has already been used")
            || t.contains("must be higher than the previously uploaded") || t.contains("already uploaded a build with build number") {
            return "build"
        }
        return nil
    }

    static func parts(_ s: String) -> [Int] { s.split(separator: ".").map { Int($0) ?? 0 } }
    static func less(_ a: String, _ b: String) -> Bool {
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p < q }
        }
        return false
    }
    /// 1.0 → 1.0.1, 1.2.3 → 1.2.4
    static func nextVersion(_ v: String) -> String {
        var p = parts(v)
        while p.count < 3 { p.append(0) }
        p[2] += 1
        return p.map(String.init).joined(separator: ".")
    }

    /// App Store versions Apple already approved or released: their trains take no more builds
    private static let closedStates: Set<String> = ["READY_FOR_SALE", "READY_FOR_DISTRIBUTION", "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE",
                                                   "PROCESSING_FOR_APP_STORE", "PROCESSING_FOR_DISTRIBUTION", "REPLACED_WITH_NEW_VERSION",
                                                   "DEVELOPER_REMOVED_FROM_SALE", "REMOVED_FROM_SALE"]

    /// Before an upload: fixes Config/Project.plist so the version and build are new to Apple. Returns what it changed.
    static func prepare(_ project: NXProject) async -> [String] {
        let root = project.url as URL
        let bundleID = project.projectConfig.bundleid ?? ""
        let (version, build) = ForkPreflight.versions(project)
        var newVersion = version
        var notes: [String] = []
        let past = history(bundleID)

        var record: ForkASCAPI.App?
        if ForkASCAccount.isConfigured { record = try? await ForkASCAPI.app(bundleID: bundleID) }

        /* the version: higher than any Apple approved, not one whose train Apple closed */
        var closed = past.filter { $0.problem == "version" }.map(\.version)
        if let record,
           let json = try? await ForkASCAPI.request("GET", "/v1/apps/\(record.id)/appStoreVersions?fields[appStoreVersions]=versionString,appStoreState&limit=200") {
            for v in json["data"] as? [[String: Any]] ?? [] {
                let a = v["attributes"] as? [String: Any] ?? [:]
                if let s = a["versionString"] as? String, let state = a["appStoreState"] as? String, closedStates.contains(state) { closed.append(s) }
            }
        }
        if let top = closed.max(by: { less($0, $1) }), !less(top, newVersion) {
            newVersion = nextVersion(top)
            notes.append("Version \(version) → \(newVersion): Apple already approved \(top) (ITMS-90062/90186), so the next upload needs a higher version.")
        }

        /* the build: past every build Apple has for this version and every earlier upload of it */
        var used = past.filter { $0.version == newVersion && ($0.problem == nil || $0.problem == "build") }.map(\.build)
        if let record {
            let q = newVersion.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? newVersion
            if let json = try? await ForkASCAPI.request("GET", "/v1/builds?filter[app]=\(record.id)&filter[preReleaseVersion.version]=\(q)&fields[builds]=version&limit=200") {
                used += (json["data"] as? [[String: Any]] ?? []).compactMap { ($0["attributes"] as? [String: Any])?["version"] as? String }
            }
        }
        var newBuild = build
        if used.contains(build) || used.contains(where: { less(build, $0) }) {
            newBuild = ForkPreflight.nextBuild(after: used, current: build)
            let top = used.max(by: { less($0, $1) }) ?? build
            notes.append("Build \(build) → \(newBuild): \(newVersion) already has build \(top) (in App Store Connect or uploaded before).")
        }

        if newVersion != version || newBuild != build {
            let url = root.appendingPathComponent("Config/Project.plist")
            var plist = ForkPreflight.readPlist(url)
            plist["NXBundleShortVersion"] = newVersion
            plist["NXBundleVersion"] = newBuild
            do { try ForkPreflight.writePlist(plist, to: url) } catch {
                return ["Could not change the version / build: \(error.localizedDescription)"]
            }
        }
        return notes
    }
}

enum ForkTestFlight {
    static let groupName = "Yo"

    /* 1.9.0: people who get every app (Settings › App Store Connect › TestFlight Testers) */
    private static let everyoneKey = "fork.testflight.everyone"
    static var everyone: [String] {
        get { UserDefaults.standard.stringArray(forKey: everyoneKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: everyoneKey) }
    }

    struct Group { let id: String; let name: String; let isInternal: Bool; let publicLink: String? }
    struct Tester { let id: String; let email: String; let name: String }
    struct TeamUser { let email: String; let name: String }

    static func groups(app: String) async throws -> [Group] {
        let json = try await ForkASCAPI.request("GET", "/v1/apps/\(app)/betaGroups?fields[betaGroups]=name,isInternalGroup,publicLinkEnabled,publicLink&limit=200")
        return (json["data"] as? [[String: Any]] ?? []).compactMap { g in
            guard let id = g["id"] as? String else { return nil }
            let a = g["attributes"] as? [String: Any] ?? [:]
            let link = (a["publicLinkEnabled"] as? Bool == true) ? a["publicLink"] as? String : nil
            return Group(id: id, name: a["name"] as? String ?? "?", isInternal: a["isInternalGroup"] as? Bool ?? false, publicLink: link)
        }.sorted { ($0.isInternal ? 0 : 1, $0.name) < ($1.isInternal ? 0 : 1, $1.name) }
    }

    static func testers(group: String) async throws -> [Tester] {
        let json = try await ForkASCAPI.request("GET", "/v1/betaGroups/\(group)/betaTesters?fields[betaTesters]=email,firstName,lastName&limit=200")
        return (json["data"] as? [[String: Any]] ?? []).compactMap { t in
            guard let id = t["id"] as? String else { return nil }
            let a = t["attributes"] as? [String: Any] ?? [:]
            let name = [a["firstName"] as? String, a["lastName"] as? String].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
            return Tester(id: id, email: a["email"] as? String ?? "", name: name)
        }.sorted { $0.email.lowercased() < $1.email.lowercased() }
    }

    /// The users of your App Store Connect team (the only people an internal group takes)
    static func teamUsers() async throws -> [TeamUser] {
        let json = try await ForkASCAPI.request("GET", "/v1/users?fields[users]=username,firstName,lastName&limit=200")
        return (json["data"] as? [[String: Any]] ?? []).compactMap { u in
            let a = u["attributes"] as? [String: Any] ?? [:]
            guard let email = a["username"] as? String else { return nil }
            let name = [a["firstName"] as? String, a["lastName"] as? String].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
            return TeamUser(email: email, name: name)
        }.sorted { $0.email.lowercased() < $1.email.lowercased() }
    }

    /// Puts a person in a group: the tester Apple already has for that e-mail, or a new one.
    /// 1.15.0: on 409 in an internal group, fixes the usual cause (the user cannot see that app) and retries once.
    static func add(email: String, first: String = "", last: String = "", toGroup group: String) async throws {
        do {
            try await addOnce(email: email, first: first, last: last, toGroup: group)
        } catch {
            let text = error.localizedDescription
            guard text.contains("409") || text.localizedCaseInsensitiveContains("cannot be assigned") else { throw error }
            let info = try? await ForkASCAPI.request("GET", "/v1/betaGroups/\(group)?fields[betaGroups]=isInternalGroup,app")
            let data = info?["data"] as? [String: Any]
            let internalGroup = (data?["attributes"] as? [String: Any])?["isInternalGroup"] as? Bool ?? false
            let appID = ((data?["relationships"] as? [String: Any])?["app"] as? [String: Any]).flatMap { ($0["data"] as? [String: Any])?["id"] as? String }
            guard internalGroup, let appID else { throw error }
            let why = await fixAccess(email: email, app: appID)
            if why.fixed {
                do { try await addOnce(email: email, first: first, last: last, toGroup: group); return } catch {}
            }
            throw ForkASCError.message("\(text)\n\n\(why.text)")
        }
    }

    /// 1.15.0: why a team user cannot go in an internal group of this app, fixing app access when possible
    private static func fixAccess(email: String, app: String) async -> (fixed: Bool, text: String) {
        let q = email.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? email
        guard let users = try? await ForkASCAPI.request("GET", "/v1/users?filter[username]=\(q)&fields[users]=username,allAppsVisible,roles&include=visibleApps&fields[apps]=bundleId&limit=5"),
              let user = (users["data"] as? [[String: Any]])?.first(where: { (($0["attributes"] as? [String: Any])?["username"] as? String)?.caseInsensitiveCompare(email) == .orderedSame }),
              let userID = user["id"] as? String else {
            return (false, "\(email) is not a user of your App Store Connect team (or has not accepted the invitation yet). An internal group only takes team users: invite it in App Store Connect > Users and Access, accept the e-mail, and add it again. Or use an external group, which takes any e-mail.")
        }
        let attrs = user["attributes"] as? [String: Any] ?? [:]
        let all = attrs["allAppsVisible"] as? Bool ?? false
        let visible = (((user["relationships"] as? [String: Any])?["visibleApps"] as? [String: Any])?["data"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
        if !all && !visible.contains(app) {
            do {
                _ = try await ForkASCAPI.request("POST", "/v1/users/\(userID)/relationships/visibleApps", body: ["data": [["type": "apps", "id": app]]])
                return (true, "\(email) could not see this app; Nyxian gave it access.")
            } catch {
                return (false, "\(email) cannot see this app in your team. In App Store Connect > Users and Access > \(email) > Apps, turn on All Apps (or add this app), then add it again. (Nyxian could not do it: \(error.localizedDescription))")
            }
        }
        if let builds = try? await ForkASCAPI.request("GET", "/v1/builds?filter[app]=\(app)&filter[processingState]=VALID&fields[builds]=version&limit=1"),
           (builds["data"] as? [[String: Any]] ?? []).isEmpty {
            return (false, "This app has no processed build yet: Apple only takes testers once a build finishes processing. Try again in a few minutes.")
        }
        return (false, "\(email) is a team user and can see this app, yet Apple refuses it. Check in App Store Connect > Users and Access that its role is not limited (Sales, Finance or Customer Support only), and that the same e-mail is not already a tester of an external group of this app.")
    }

    private static func addOnce(email: String, first: String, last: String, toGroup group: String) async throws {
        let q = email.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? email
        let existing = try await ForkASCAPI.request("GET", "/v1/betaTesters?filter[email]=\(q)&fields[betaTesters]=email&limit=5")
        if let testerID = (existing["data"] as? [[String: Any]])?.first?["id"] as? String {
            _ = try await ForkASCAPI.request("POST", "/v1/betaGroups/\(group)/relationships/betaTesters", body: ["data": [["type": "betaTesters", "id": testerID]]])
        } else {
            var attributes: [String: Any] = ["email": email]
            if !first.isEmpty { attributes["firstName"] = first }
            if !last.isEmpty { attributes["lastName"] = last }
            _ = try await ForkASCAPI.request("POST", "/v1/betaTesters", body: [
                "data": [
                    "type": "betaTesters",
                    "attributes": attributes,
                    "relationships": ["betaGroups": ["data": [["type": "betaGroups", "id": group]]]]
                ]
            ])
        }
    }

    static func remove(tester: String, fromGroup group: String) async throws {
        _ = try await ForkASCAPI.request("DELETE", "/v1/betaGroups/\(group)/relationships/betaTesters", body: ["data": [["type": "betaTesters", "id": tester]]])
    }

    /// The internal group "Yo" of an app (made with automatic distribution when missing)
    static func internalGroup(app: String) async throws -> String {
        if let g = try await groups(app: app).first(where: { $0.isInternal && $0.name == groupName }) { return g.id }
        let created = try await ForkASCAPI.request("POST", "/v1/betaGroups", body: [
            "data": [
                "type": "betaGroups",
                "attributes": ["name": groupName, "isInternalGroup": true, "hasAccessToAllBuilds": true],
                "relationships": ["app": ["data": ["type": "apps", "id": app]]]
            ]
        ])
        guard let id = (created["data"] as? [String: Any])?["id"] as? String else { throw ForkASCError.message("Could not make the group \"\(groupName)\".") }
        return id
    }

    static func ensureInternalGroup(bundleID: String) async -> [String] {
        var notes: [String] = []
        do {
            guard let app = try await ForkASCAPI.app(bundleID: bundleID) else { return ["TestFlight: no app \(bundleID) in App Store Connect yet."] }
            /* the group */
            let groups = try await ForkASCAPI.request("GET", "/v1/apps/\(app.id)/betaGroups?fields[betaGroups]=name,isInternalGroup,hasAccessToAllBuilds&limit=200")
            var groupID: String?
            for g in groups["data"] as? [[String: Any]] ?? [] {
                let a = g["attributes"] as? [String: Any] ?? [:]
                if a["isInternalGroup"] as? Bool == true && a["name"] as? String == groupName { groupID = g["id"] as? String }
            }
            if groupID == nil {
                let created = try await ForkASCAPI.request("POST", "/v1/betaGroups", body: [
                    "data": [
                        "type": "betaGroups",
                        "attributes": ["name": groupName, "isInternalGroup": true, "hasAccessToAllBuilds": true],
                        "relationships": ["app": ["data": ["type": "apps", "id": app.id]]]
                    ]
                ])
                groupID = (created["data"] as? [String: Any])?["id"] as? String
                notes.append("TestFlight: internal group \"\(groupName)\" made, with automatic distribution.")
            }
            guard let groupID else { return notes + ["TestFlight: could not make the group \"\(groupName)\"."] }

            /* you: the Account Holder (or the only Admin) of App Store Connect */
            let users = try await ForkASCAPI.request("GET", "/v1/users?fields[users]=username,firstName,lastName,roles&limit=200")
            let list = (users["data"] as? [[String: Any]] ?? []).compactMap { $0["attributes"] as? [String: Any] }
            guard let me = list.first(where: { ($0["roles"] as? [String] ?? []).contains("ACCOUNT_HOLDER") }) ?? (list.count == 1 ? list.first : nil),
                  let email = me["username"] as? String else {
                return notes + ["TestFlight: add yourself to \"\(groupName)\" once in App Store Connect › TestFlight (several users, none is the Account Holder)."]
            }
            /* 1.9.0: you, then everyone in "Testers of all my apps" */
            var people: [(email: String, first: String, last: String)] = [(email, me["firstName"] as? String ?? "", me["lastName"] as? String ?? "")]
            for other in everyone where other.caseInsensitiveCompare(email) != .orderedSame {
                people.append((other, "", ""))
            }
            let inGroup = try await testers(group: groupID)
            for person in people {
                if inGroup.contains(where: { $0.email.caseInsensitiveCompare(person.email) == .orderedSame }) { continue }
                do {
                    try await add(email: person.email, first: person.first, last: person.last, toGroup: groupID)
                    notes.append("TestFlight: \(person.email) added to \"\(groupName)\". For a new app, the invitation e-mail is accepted once; after that each build appears in TestFlight by itself.")
                } catch {
                    if person.email == email { throw error }
                    notes.append("TestFlight: \(person.email) not added: \(error.localizedDescription)")
                }
            }
            if notes.isEmpty { notes.append("TestFlight: you\(people.count > 1 ? " and your \(people.count - 1) tester(s)" : "") are in \"\(groupName)\": new builds reach TestFlight by themselves.") }
        } catch {
            let text = error.localizedDescription
            if text.contains("409") || text.localizedCaseInsensitiveContains("cannot be assigned") {
                notes.append("TestFlight: Apple adds testers once the build is ready; Nyxian will add you then (409 for now).")
            } else {
                notes.append("TestFlight: \(text)")
            }
        }
        return notes
    }
}

// MARK: - Report screen

final class ForkPreflightViewController: UITableViewController {
    private var findings: [ForkPreflightFinding]
    private let recheck: (() async -> [ForkPreflightFinding])?
    private let action: (title: String, run: () -> Void)?
    private let note: String

    init(title: String, note: String, findings: [ForkPreflightFinding],
         recheck: (() async -> [ForkPreflightFinding])? = nil, action: (title: String, run: () -> Void)? = nil) {
        self.findings = findings
        self.recheck = recheck
        self.action = action
        self.note = note
        super.init(style: .insetGrouped)
        self.title = title
    }

    required init?(coder: NSCoder) { fatalError() }

    private var errors: Int { findings.filter { $0.level == .error }.count }

    override func viewDidLoad() {
        super.viewDidLoad()
        let copy = UIBarButtonItem(image: UIImage(systemName: "doc.on.doc"), style: .plain, target: self, action: #selector(copyReport))
        /* 1.10.0: the action (Xcode → App Store Connect) also at the top: no scrolling down to it */
        if let action {
            let go = UIBarButtonItem(title: "Subir", image: UIImage(systemName: "icloud.and.arrow.up.fill"), primaryAction: UIAction { [weak self] _ in
                self?.dismiss(animated: true) { action.run() }
            })
            go.accessibilityLabel = action.title
            navigationItem.rightBarButtonItems = [go, copy]
        } else {
            navigationItem.rightBarButtonItem = copy
        }
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(close))
    }

    @objc private func close() { dismiss(animated: true) }

    @objc private func copyReport() {
        UIPasteboard.general.string = ([title ?? "Preflight", note] + findings.map { f in
            "[\(["ERROR", "WARNING", "INFO", "OK"][f.level.rawValue])]\(f.code.map { " \($0)" } ?? "") \(f.title)\n  \(f.detail)"
        }).joined(separator: "\n")
    }

    override func numberOfSections(in tableView: UITableView) -> Int { action == nil ? 1 : 2 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? findings.count : 1 }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "\(errors) error\(errors == 1 ? "" : "s") · \(findings.filter { $0.level == .warning }.count) warning(s)" : nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? { section == 0 ? note : nil }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 1, let action {
            let c = UITableViewCell(style: .default, reuseIdentifier: nil)
            c.textLabel?.text = errors > 0 ? "\(action.title) anyway" : action.title
            c.textLabel?.textColor = errors > 0 ? .systemOrange : .systemBlue
            c.imageView?.image = UIImage(systemName: "arrow.up.circle.fill")
            return c
        }
        let f = findings[indexPath.row]
        let c = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        c.textLabel?.text = (f.code.map { "\($0) · " } ?? "") + f.title
        c.textLabel?.numberOfLines = 0
        c.textLabel?.font = .preferredFont(forTextStyle: .subheadline)
        c.detailTextLabel?.text = f.detail + (f.fix.map { "\n→ \($0.label)" } ?? "")
        c.detailTextLabel?.numberOfLines = 0
        c.detailTextLabel?.textColor = .secondaryLabel
        let symbols = ["xmark.octagon.fill", "exclamationmark.triangle.fill", "info.circle.fill", "checkmark.circle.fill"]
        let colors: [UIColor] = [.systemRed, .systemOrange, .systemBlue, .systemGreen]
        c.imageView?.image = UIImage(systemName: symbols[f.level.rawValue])
        c.imageView?.tintColor = colors[f.level.rawValue]
        c.accessoryType = f.fix == nil ? .none : .detailButton
        c.selectionStyle = f.fix == nil ? .none : .default
        return c
    }

    override func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        self.tableView(tableView, didSelectRowAt: indexPath)
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1, let action {
            dismiss(animated: true) { action.run() }
            return
        }
        guard let fix = findings[indexPath.row].fix else { return }
        if case .appRecord(let bundleID, let name) = fix {
            Task { @MainActor in
                var note = "\(bundleID) is registered and copied. In App Store Connect: + › New App › iOS, Name, Language, Bundle ID (pick \(bundleID) in the list), SKU (paste it), Full Access › Create. Then Preflight again."
                do { _ = try await ForkASCProvisioning.bundleIDResource(bundleID, name: name) } catch {
                    note = "Could not register \(bundleID): \(error.localizedDescription)\nIt is copied anyway; register it at developer.apple.com › Identifiers if New App does not list it."
                }
                UIPasteboard.general.string = bundleID
                let done = UIAlertController(title: "App Store Connect", message: note, preferredStyle: .alert)
                done.addAction(UIAlertAction(title: "Open Apps", style: .default) { _ in
                    if let url = URL(string: "https://appstoreconnect.apple.com/apps") { UIApplication.shared.open(url) }
                })
                done.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                self.present(done, animated: true)
            }
            return
        }
        if case .iCloudContainer(let ids) = fix {
            UIPasteboard.general.string = ids.first
            let more = ids.count > 1 ? " (then the others: \(ids.dropFirst().joined(separator: ", ")))" : ""
            let steps = UIAlertController(title: "iCloud container",
                                          message: "\(ids.first ?? "") is copied\(more). At developer.apple.com › Identifiers: + › iCloud Containers › Continue › Description (any name), Identifier: paste › Continue › Register. Once per container; if it already exists, nothing to do. Xcode on Mac assigns it to the app when it signs (for an .ipa upload: Identifiers › the App ID › iCloud › Configure › tick it).",
                                          preferredStyle: .alert)
            steps.addAction(UIAlertAction(title: "Open iCloud Containers", style: .default) { _ in
                if let url = URL(string: "https://developer.apple.com/account/resources/identifiers/list/cloudContainer") { UIApplication.shared.open(url) }
            })
            steps.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(steps, animated: true)
            return
        }
        if case .encryptionExempt = fix {
            let ask = UIAlertController(title: "Standard encryption only?",
                                        message: "Choose this only if the app uses no encryption of its own: HTTPS, Apple's frameworks (CryptoKit, Keychain, Data Protection) count as exempt. Nyxian writes ITSAppUsesNonExemptEncryption = NO in Info-extra.plist; it is your declaration to Apple.",
                                        preferredStyle: .alert)
            ask.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            ask.addAction(UIAlertAction(title: "Only standard encryption", style: .default) { _ in self.apply(fix) })
            present(ask, animated: true)
            return
        }
        apply(fix)
    }

    private func apply(_ fix: ForkPreflightFix) {
        do { try ForkPreflight.apply(fix) } catch {
            let a = UIAlertController(title: "Could not fix it", message: error.localizedDescription, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default))
            present(a, animated: true)
            return
        }
        guard let recheck else { return }
        Task { @MainActor in
            self.findings = await recheck()
            self.tableView.reloadData()
        }
    }
}
