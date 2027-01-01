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
 Fork doctoralvarez/Nyxian — version 1.19.0
 Changelog:
  - 1.19.0 (2026-12-31 19:30 America/Mazatlan): two (or more) uploads at the same time: Subir a Connect on one app, back to
    Projects, Subir a Connect on another; each goes to its own App Store runner of your Mac (appstore-mac and
    appstore-mac-2) and the window lists every upload in "Uploads in Progress", each in its own row with its
    progress (which Mac, step, bar), and how it ended (uploaded / failed / cancelled). A tap: Cancel This Upload
    or Open on GitHub. Last Upload, Refresh State and Cancel follow this window's own app; an upload of another
    app no longer takes its place. Uploads left on their way when Nyxian closed are followed again. Needs proper testing.
  - 1.18.0 (2026-12-29 16:45 America/Mazatlan): at the bottom, "Recent Uploads": the last 1 to 3 uploads to
    Xcode on Mac (app, uploaded / failed / cut off / cancelled / running, the step it reached, when and how
    long); a tap opens that run on GitHub. Read again when the window appears and with Refresh State.
  - 1.17.2 (2026-12-29 16:30 America/Mazatlan): Refresh State no longer crashes when the Mac's answer
    arrives: the rows of the state section now use the count the table was given (the Cancel row disappeared
    between the count and the drawing, so a message row pointed past the end of the list). Needs proper testing.
  - 1.17.1 (2026-12-27 18:24 America/Mazatlan): the asset-catalog release is made on the storage repository's
    default branch (target_commitish named a branch of the Nyxian repository that nyxian-sdk does not have:
    GitHub 422 Validation Failed).
  - 1.17.0 (2026-12-27 17:23 America/Mazatlan): App icon (Set App Icon, App Store Connect › App Icon): compiled on your Mac
    first (iOS Asset Catalog workflow 1.2.0 picks a free runner of your Mac, GitHub's Mac otherwise); an icon
    already compiled is not sent again; the answer is looked for every 4 s (was 15 s); a failure on the Mac
    (<request>-error.txt) stops the wait at once with its reason; the note says which Mac compiled it.
    Needs proper testing.
  - 1.16.0 (2026-12-21 08:35 America/Mazatlan): Subir a Connect: the window now reaches its very bottom
    (scrolls again once the rows have their real heights). While the upload is
    still in Preflight, Refresh State shows what it is doing (it said
    "Cancelled"), Cancel This Upload stops it, and "already being uploaded"
    offers Show Its Progress / Cancel Current Job and Start a New One (only
    Close before). A cancelled or replaced Preflight never sends anything.
  - 1.15.0 (2026-12-20 18:15 America/Mazatlan): one upload per app at a time. Subir a Connect (or the Xcode
    button) while that app is already being checked or sent no longer starts a second App Store (Xcode) run
    (two taps sent two runs 10 s apart, each with its own request): it asks Show Its Progress / Cancel It and
    Send Again / Close. Needs proper testing.
  - 1.14.0 (2026-12-20 17:40 America/Mazatlan): Subir a Connect goes straight through Preflight → Xcode on
    Mac → App Store Connect for the chosen app, with no Preflight window (what
    it found is listed in Last Upload); only an app that does not compile in
    Nyxian stops at the window. The window stays scrolled to its bottom (Last
    Upload, Refresh State, Cancel This Upload) on every change until you scroll.
  - 1.13.0 (2026-12-20 17:10 America/Mazatlan): version and build by themselves. Before Xcode → App Store
    Connect (Subir a Connect too) ForkBuildNumbers.prepare moves the build past
    what App Store Connect and earlier uploads have (and the version when Apple
    closed it). Every upload is remembered, uploaded or not; when Xcode's log
    says the build was already used or the version is closed, the numbers are
    fixed and the upload is sent again once by itself.
  - 1.12.0 (2026-12-20 15:55 America/Mazatlan): Subir a Connect goes straight to Xcode → App Store Connect
    when Preflight finds no errors (its window only shows up when something
    must be fixed); the status follows from the start.
  - 1.11.0 (2026-12-20 15:00 America/Mazatlan): uploadOnAppear — opened from the projects list (hold a
    project › Subir a Connect) it runs Preflight, then Xcode → App Store Connect
    for that app right away, with Last upload following it; a Done button when
    it is opened on its own.
  - 1.10.0 (2026-12-18 14:45 America/Mazatlan): "Xcode on Mac (recommended)" is the first section of the
    App Store Connect screen (it was fourth, under API Key, Distribution Signing and App Icon), so the apps
    to upload show without scrolling. Sections are named by their constant, not by position.
  - 1.9.0 (2026-12-17 21:10 America/Mazatlan): TestFlight Testers (button "TestFlight", top right):
    your apps › their TestFlight groups › who is in each. + adds a person (an
    internal group offers your team's users; an external one takes any
    e-mail and name), swipe takes them out, a group's public link is copied
    with a tap. "Testers of all my apps": a person put there goes into the
    internal group "Yo" of every app now and of each app Xcode on Mac uploads
    later (ForkAppStorePreflight 1.9.0).
  - 1.8.0 (2026-12-17 18:55 America/Mazatlan): Set App Icon… compiles the icon into Assets.car by itself
    (ForkASCIconCompiler.autoCompile: actool on a Mac, in the background), so the
    next .ipa already carries it; a newer icon replaces a compile still running.
    Preflight's status says it compiles the app in Nyxian first.
  - 1.7.0 (2026-12-17 16:25 America/Mazatlan): Last Upload has "Cancel This Upload" while an upload is on
    its way (waiting for a Mac, or GitHub's Mac too slow): it cancels the run on
    GitHub, cleans its files and stops following it, so you can turn on your Mac
    and send it again. Refresh State keeps the last progress instead of going
    back to "Waiting for a Mac" (ForkAppStorePreflight 1.7.0).
  - 1.6.0 (2026-12-15 21:04 America/Mazatlan): Last upload no longer says "No upload
    yet" after closing or updating Nyxian while an app is in Xcode or on
    its way to App Store Connect: the upload is remembered, the screen
    follows it again when it opens, and Refresh State shows how it is going
    now (which Mac, step, percentage) or how it ended — failed, uploaded,
    or Apple's processing state (VALID / INVALID / PROCESSING).
  - 1.5.1 (2026-11-23): when Apple finishes processing the build (VALID),
    Nyxian puts you in the TestFlight group "Yo" again if that failed right
    after the upload (409 "Tester(s) cannot be assigned" while no build is
    ready yet).
  - 1.5.0 (2026-11-23): opening App Store Connect declares
    ITSAppUsesNonExemptEncryption = NO in every app project that lacks it (your
    rule); after Xcode on Mac uploads, the app gets the internal TestFlight
    group "Yo" with automatic distribution and you in it.
  - 1.4.0 (2026-11-23): Xcode on Mac scrolls down to Last Upload and stays
    there while it works, so you see each step as it happens; at the end it
    says plainly how it went: ✅ ** ARCHIVE SUCCEEDED ** (and the upload), or
    ❌ where Xcode stopped and where its log is.
  - 1.3.2 (2026-11-22): App Icon (Assets.car) goes through the private
    repository, like Xcode on Mac: the icon is no longer on the public fork's
    release, and the token needs the same permissions for both ("Contents:
    Read and write" on the private repository, "Actions: Read and write" on
    the fork). Before it asked for Contents on the public fork (GitHub 403).
  - 1.3.1 (2026-11-22): Increased Memory Limit and Extended Virtual Addressing
    for the apps and widgets that ask for them: Xcode on Mac's automatic
    signing turns them on for the App ID (Apple's App Store Connect API refuses
    them), and the .ipa upload says when a profile lacks them.
  - 1.3.0 (2026-11-22): iCloud and Push Notifications through your Apple
    Developer account, only for the app and widgets that ask for them (Export ›
    Capabilities of each project): Nyxian turns ICLOUD / PUSH_NOTIFICATIONS on
    for their bundle IDs (and App Groups), before the App Store profiles are
    made and before Xcode on Mac signs. iCloud containers cannot be made with
    the API: Nyxian says which one to create and assign, once.
  - 1.2.0 (2026-11-22): "Xcode on Mac (recommended)": Preflight of each app
    project (ForkAppStorePreflight.swift) with fixes, then the projects go to
    Xcode on your Mac (GitHub's when it is off), which builds, signs and
    uploads the app; the build's processing is followed. The .ipa upload has
    a Preflight too (Preflight .ipa, and a report before each upload).
  - 1.1.0 (2026-11-22): automatic signing with the API key: the bundle IDs of the
    app and of each extension are registered, App Groups turned on, and one App
    Store profile made per bundle ID with the distribution certificate (imported
    .p12, or one created here from a key made on the device). zsign signs each
    bundle with its own profile, with CodeResources and embedded profiles
    (ZSigner signAppStore). App Icon: Config/AppIcon.png goes to Apple's actool
    on a Mac (iOS Asset Catalog workflow) and Assets.car comes back into
    Config/AssetCatalog, which Export puts in the app.
  - 1.0.0 (2026-11-22): Settings › App Store Connect. Your App Store Connect
    API key (Issuer ID, Key ID, .p8) signs the requests (ES256 JWT, CryptoKit);
    "Test Connection" lists your apps. Your Apple Distribution certificate
    (.p12 + password) and App Store provisioning profiles sign an .ipa for the
    App Store (zsign, apps without extensions for now), and the .ipa goes up
    with Apple's Build Uploads API (buildUploads / buildUploadFiles, the parts
    to Apple's presigned URLs, commit), then its processing state is followed.
    Secrets stay in this device's Keychain.
*/

import UIKit
import Foundation
import CryptoKit
import Security
import UniformTypeIdentifiers

// MARK: - Keychain

enum ForkASCKeychain {
    static let service = "doctoralvarez.nyxian.appstoreconnect"

    static func set(_ data: Data, for account: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess else { return nil }
        return out as? Data
    }

    static func delete(_ account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Account

enum ForkASCAccount {
    static let issuerKey = "fork.asc.issuerID"
    static let keyIDKey = "fork.asc.keyID"

    static var issuerID: String {
        get { UserDefaults.standard.string(forKey: issuerKey) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: issuerKey) }
    }

    static var keyID: String {
        get { UserDefaults.standard.string(forKey: keyIDKey) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: keyIDKey) }
    }

    static var privateKeyPEM: String? {
        guard let d = ForkASCKeychain.get("p8") else { return nil }
        return String(data: d, encoding: .utf8)
    }

    static var p12: Data? { ForkASCKeychain.get("p12") }
    static var p12Password: String {
        get { ForkASCKeychain.get("p12pass").flatMap { String(data: $0, encoding: .utf8) } ?? "" }
        set { ForkASCKeychain.set(Data(newValue.utf8), for: "p12pass") }
    }

    static var isConfigured: Bool { !issuerID.isEmpty && !keyID.isEmpty && privateKeyPEM != nil }

    /// Key ID from a file named AuthKey_<KEYID>.p8
    static func keyID(fromFileName name: String) -> String? {
        let base = (name as NSString).deletingPathExtension
        guard base.hasPrefix("AuthKey_") else { return nil }
        let id = String(base.dropFirst("AuthKey_".count))
        return id.isEmpty ? nil : id
    }
}

// MARK: - JWT (ES256)

enum ForkASCError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let m): return m }
    }
}

enum ForkASCAuth {
    private static var cached: (token: String, expires: Date)?

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// A token for api.appstoreconnect.apple.com (valid 19 minutes, reused for 15)
    static func token() throws -> String {
        if let c = cached, c.expires > Date() { return c.token }
        guard ForkASCAccount.isConfigured, let pem = ForkASCAccount.privateKeyPEM else {
            throw ForkASCError.message("Add your Issuer ID, Key ID and .p8 key first (Settings › App Store Connect).")
        }
        let key: P256.Signing.PrivateKey
        do {
            key = try P256.Signing.PrivateKey(pemRepresentation: pem)
        } catch {
            throw ForkASCError.message("The .p8 key could not be read: \(error.localizedDescription)")
        }
        let now = Int(Date().timeIntervalSince1970)
        let header: [String: Any] = ["alg": "ES256", "kid": ForkASCAccount.keyID, "typ": "JWT"]
        let payload: [String: Any] = ["iss": ForkASCAccount.issuerID, "iat": now, "exp": now + 19 * 60, "aud": "appstoreconnect-v1"]
        let h = base64URL(try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys]))
        let p = base64URL(try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]))
        let input = "\(h).\(p)"
        let signature = try key.signature(for: Data(input.utf8)).rawRepresentation
        let token = "\(input).\(base64URL(signature))"
        cached = (token, Date().addingTimeInterval(15 * 60))
        return token
    }

    static func reset() { cached = nil }
}

// MARK: - API

enum ForkASCAPI {
    static let base = URL(string: "https://api.appstoreconnect.apple.com")!

    /// JSON request to App Store Connect; errors come back as Apple's own text
    static func request(_ method: String, _ path: String, body: [String: Any]? = nil) async throws -> [String: Any] {
        guard let url = URL(string: path, relativeTo: base) else { throw ForkASCError.message("Bad path \(path)") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 60
        req.setValue("Bearer \(try ForkASCAuth.token())", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
        if status >= 400 || status == 0 {
            if status == 401 { ForkASCAuth.reset() }
            throw ForkASCError.message("App Store Connect (\(status)): \(describeErrors(json) ?? HTTPURLResponse.localizedString(forStatusCode: status))")
        }
        return json
    }

    static func describeErrors(_ json: [String: Any]) -> String? {
        guard let errors = json["errors"] as? [[String: Any]], !errors.isEmpty else { return nil }
        return errors.map { e in
            let title = e["title"] as? String ?? ""
            let detail = e["detail"] as? String ?? ""
            let code = e["code"] as? String ?? ""
            return [title, detail, code.isEmpty ? "" : "(\(code))"].filter { !$0.isEmpty }.joined(separator: " ")
        }.joined(separator: "\n")
    }

    struct App { let id: String; let name: String; let bundleID: String }

    static func apps() async throws -> [App] {
        let json = try await request("GET", "/v1/apps?limit=200&fields[apps]=name,bundleId")
        let data = json["data"] as? [[String: Any]] ?? []
        return data.compactMap { item in
            guard let id = item["id"] as? String, let a = item["attributes"] as? [String: Any] else { return nil }
            return App(id: id, name: a["name"] as? String ?? "", bundleID: a["bundleId"] as? String ?? "")
        }
    }

    static func app(bundleID: String) async throws -> App? {
        let q = bundleID.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? bundleID
        let json = try await request("GET", "/v1/apps?filter[bundleId]=\(q)&fields[apps]=name,bundleId")
        let data = json["data"] as? [[String: Any]] ?? []
        for item in data {
            guard let id = item["id"] as? String, let a = item["attributes"] as? [String: Any] else { continue }
            if (a["bundleId"] as? String) == bundleID {
                return App(id: id, name: a["name"] as? String ?? "", bundleID: bundleID)
            }
        }
        return nil
    }
}

// MARK: - Provisioning profiles

struct ForkASCProfile {
    let url: URL
    let name: String
    let teamID: String
    let appIDPattern: String       // e.g. com.example.app or com.example.*
    let expires: Date?
    let isAppStore: Bool
    let data: Data

    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("AppStoreConnect/Profiles", isDirectory: true)
    }

    /// The plist inside the CMS envelope of a .mobileprovision
    static func plist(from data: Data) -> [String: Any]? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else { return nil }
        let slice = data[start.lowerBound..<end.upperBound]
        return (try? PropertyListSerialization.propertyList(from: Data(slice), format: nil)) as? [String: Any]
    }

    init?(url: URL) {
        guard let data = try? Data(contentsOf: url), let p = ForkASCProfile.plist(from: data) else { return nil }
        self.url = url
        self.data = data
        self.name = p["Name"] as? String ?? url.deletingPathExtension().lastPathComponent
        self.teamID = (p["TeamIdentifier"] as? [String])?.first ?? ""
        let ent = p["Entitlements"] as? [String: Any] ?? [:]
        let appID = ent["application-identifier"] as? String ?? ""
        let prefix = teamID.isEmpty ? "" : teamID + "."
        self.appIDPattern = appID.hasPrefix(prefix) ? String(appID.dropFirst(prefix.count)) : appID
        self.expires = p["ExpirationDate"] as? Date
        let devices = p["ProvisionedDevices"] as? [Any]
        let allDevices = p["ProvisionsAllDevices"] as? Bool ?? false
        let debug = ent["get-task-allow"] as? Bool ?? false
        self.isAppStore = devices == nil && !allDevices && !debug
    }

    func matches(_ bundleID: String) -> Bool {
        if appIDPattern == "*" { return true }
        if appIDPattern.hasSuffix(".*") { return bundleID.hasPrefix(String(appIDPattern.dropLast(1))) }
        return appIDPattern == bundleID
    }

    var expired: Bool { (expires ?? .distantFuture) < Date() }

    static func all() -> [ForkASCProfile] {
        let fm = FileManager.default
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let urls = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return urls.filter { $0.pathExtension == "mobileprovision" }.compactMap { ForkASCProfile(url: $0) }
            .sorted { $0.name < $1.name }
    }

    /// The App Store profile for this bundle ID (an exact one before a wildcard)
    static func best(for bundleID: String) -> ForkASCProfile? {
        let candidates = all().filter { $0.isAppStore && !$0.expired && $0.matches(bundleID) }
        return candidates.first(where: { $0.appIDPattern == bundleID }) ?? candidates.first
    }
}

// MARK: - .ipa: read, sign, upload

struct ForkASCIPAInfo {
    let ipa: URL
    let workFolder: URL
    let appFolder: URL
    let bundleID: String
    let version: String
    let build: String
    let name: String
    let extensions: [String]
}

enum ForkASCPipeline {
    static func workRoot() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("AppStoreConnect", isDirectory: true)
    }

    static func inspect(_ ipa: URL) throws -> ForkASCIPAInfo {
        let fm = FileManager.default
        let work = workRoot().appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        guard unzipArchiveAtPath(ipa.path, work.path) else { throw ForkASCError.message("The .ipa could not be opened (is it a zip with Payload/?).") }
        let payload = work.appendingPathComponent("Payload")
        guard let app = (try? fm.contentsOfDirectory(at: payload, includingPropertiesForKeys: nil))?.first(where: { $0.pathExtension == "app" }) else {
            throw ForkASCError.message("The .ipa has no Payload/<Name>.app.")
        }
        guard let data = try? Data(contentsOf: app.appendingPathComponent("Info.plist")),
              let info = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] else {
            throw ForkASCError.message("The app has no readable Info.plist.")
        }
        let plugIns = app.appendingPathComponent("PlugIns")
        let exts = ((try? fm.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "appex" }
            .compactMap { url -> String? in
                guard let d = try? Data(contentsOf: url.appendingPathComponent("Info.plist")),
                      let p = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any] else { return nil }
                return p["CFBundleIdentifier"] as? String
            }
        return ForkASCIPAInfo(ipa: ipa, workFolder: work, appFolder: app,
                              bundleID: info["CFBundleIdentifier"] as? String ?? "",
                              version: info["CFBundleShortVersionString"] as? String ?? "",
                              build: info["CFBundleVersion"] as? String ?? "",
                              name: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? app.deletingPathExtension().lastPathComponent,
                              extensions: exts)
    }

    /// Payload/<App>.app or its PlugIns/<X>.appex with this bundle ID
    static func bundleURL(_ info: ForkASCIPAInfo, identifier: String) -> URL? {
        if identifier == info.bundleID { return info.appFolder }
        let plugIns = info.appFolder.appendingPathComponent("PlugIns")
        return ((try? FileManager.default.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)) ?? []).first {
            ForkPreflight.readPlist($0.appendingPathComponent("Info.plist"))["CFBundleIdentifier"] as? String == identifier
        }
    }

    /// Every bundle ID to sign: the app first, then its extensions
    static func bundleIDs(_ info: ForkASCIPAInfo) -> [String] { [info.bundleID] + info.extensions }

    /// The imported App Store profiles for the app and each extension, or what is missing
    static func importedProfiles(_ info: ForkASCIPAInfo) -> (profiles: [String: Data], missing: [String]) {
        var found: [String: Data] = [:]
        var missing: [String] = []
        for id in bundleIDs(info) {
            if let p = ForkASCProfile.best(for: id) { found[id] = p.data } else { missing.append(id) }
        }
        return (found, missing)
    }

    /// Signs Payload/<App>.app and each .appex with its own App Store profile; returns the new .ipa
    static func signForAppStore(_ info: ForkASCIPAInfo, profiles: [String: Data]) async throws -> URL {
        guard let p12 = ForkASCAccount.p12 else { throw ForkASCError.message("No distribution certificate: import a .p12 or create one.") }
        let missing = bundleIDs(info).filter { profiles[$0] == nil }
        if !missing.isEmpty { throw ForkASCError.message("No App Store profile for \(missing.joined(separator: ", ")).") }
        let fm = FileManager.default
        /* the old signatures and profiles go; zsign writes the App Store ones
           (entitlements from each profile, CodeResources, embedded.mobileprovision) */
        var bundles: [URL] = [info.appFolder]
        let plugIns = info.appFolder.appendingPathComponent("PlugIns")
        bundles += ((try? fm.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "appex" }
        for bundle in bundles {
            try? fm.removeItem(at: bundle.appendingPathComponent("_CodeSignature"))
            try? fm.removeItem(at: bundle.appendingPathComponent("embedded.mobileprovision"))
        }
        let password = ForkASCAccount.p12Password
        let ok: Bool = try await withCheckedThrowingContinuation { cont in
            _ = ZSigner.signAppStore(withAppPath: info.appFolder.path, profiles: profiles, key: p12, pass: password) { success, error in
                if let error, !success { cont.resume(throwing: error) } else { cont.resume(returning: success) }
            }
        }
        guard ok else { throw ForkASCError.message("Signing failed: check the .p12 password and that the profiles were made for this certificate.") }
        let out = workRoot().appendingPathComponent("\(info.name)-AppStore-\(info.build).ipa")
        try? fm.removeItem(at: out)
        zipDirectoryAtPath(info.workFolder.appendingPathComponent("Payload").path, out.path, true)
        guard fm.fileExists(atPath: out.path) else { throw ForkASCError.message("The signed .ipa could not be written.") }
        return out
    }

    /// Uploads the .ipa (Build Uploads API); returns the build upload ID
    static func upload(_ ipa: URL, info: ForkASCIPAInfo, progress: @escaping (Double, String) -> Void) async throws -> String {
        progress(0, "Looking for \(info.bundleID) in App Store Connect…")
        guard let app = try await ForkASCAPI.app(bundleID: info.bundleID) else {
            throw ForkASCError.message("App Store Connect has no app with the bundle ID \(info.bundleID). Create it first (App Store Connect › Apps › +).")
        }
        let size = (try FileManager.default.attributesOfItem(atPath: ipa.path)[.size] as? NSNumber)?.int64Value ?? 0
        progress(0, "Creating the build upload \(info.version) (\(info.build)) for \(app.name)…")
        let upload = try await ForkASCAPI.request("POST", "/v1/buildUploads", body: [
            "data": [
                "type": "buildUploads",
                "attributes": [
                    "cfBundleShortVersionString": info.version,
                    "cfBundleVersion": info.build,
                    "platform": "IOS"
                ],
                "relationships": ["app": ["data": ["type": "apps", "id": app.id]]]
            ]
        ])
        guard let uploadID = (upload["data"] as? [String: Any])?["id"] as? String else {
            throw ForkASCError.message("App Store Connect did not return a build upload.")
        }
        let reservation = try await ForkASCAPI.request("POST", "/v1/buildUploadFiles", body: [
            "data": [
                "type": "buildUploadFiles",
                "attributes": [
                    "assetType": "ASSET",
                    "fileName": ipa.lastPathComponent,
                    "fileSize": size,
                    "uti": "com.apple.ipa"
                ],
                "relationships": ["buildUpload": ["data": ["type": "buildUploads", "id": uploadID]]]
            ]
        ])
        guard let file = reservation["data"] as? [String: Any], let fileID = file["id"] as? String,
              let attrs = file["attributes"] as? [String: Any],
              let operations = attrs["uploadOperations"] as? [[String: Any]], !operations.isEmpty else {
            throw ForkASCError.message("App Store Connect did not return where to upload the file.")
        }

        /* the parts, to Apple's presigned URLs (no Authorization header) */
        let handle = try FileHandle(forReadingFrom: ipa)
        defer { try? handle.close() }
        var sent: Int64 = 0
        for (index, op) in operations.enumerated() {
            guard let urlText = op["url"] as? String, let url = URL(string: urlText) else { continue }
            let offset = (op["offset"] as? NSNumber)?.int64Value ?? 0
            let length = (op["length"] as? NSNumber)?.intValue ?? 0
            try handle.seek(toOffset: UInt64(offset))
            let chunk = handle.readData(ofLength: length)
            var req = URLRequest(url: url)
            req.httpMethod = op["method"] as? String ?? "PUT"
            req.timeoutInterval = 300
            for h in op["requestHeaders"] as? [[String: Any]] ?? [] {
                if let n = h["name"] as? String, let v = h["value"] as? String { req.setValue(v, forHTTPHeaderField: n) }
            }
            var attempt = 0
            while true {
                do {
                    let (_, response) = try await URLSession.shared.upload(for: req, from: chunk)
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                    if status >= 200 && status < 300 { break }
                    throw ForkASCError.message("Part \(index + 1) of \(operations.count) was refused (\(status)).")
                } catch {
                    attempt += 1
                    if attempt >= 3 { throw error }
                    try await Task.sleep(nanoseconds: 2_000_000_000)
                }
            }
            sent += Int64(chunk.count)
            let fraction = size > 0 ? Double(sent) / Double(size) : 1
            progress(fraction, "Uploading part \(index + 1) of \(operations.count)…")
        }

        progress(1, "Committing the upload…")
        _ = try await ForkASCAPI.request("PATCH", "/v1/buildUploadFiles/\(fileID)", body: [
            "data": ["type": "buildUploadFiles", "id": fileID, "attributes": ["uploaded": true]]
        ])
        return uploadID
    }

    struct State {
        let state: String
        let messages: [String]
        var finished: Bool { state == "COMPLETE" || state == "FAILED" }
    }

    static func state(of uploadID: String) async throws -> State {
        let json = try await ForkASCAPI.request("GET", "/v1/buildUploads/\(uploadID)")
        let attrs = (json["data"] as? [String: Any])?["attributes"] as? [String: Any] ?? [:]
        let st = attrs["state"] as? [String: Any] ?? [:]
        var messages: [String] = []
        for (kind, label) in [("errors", "Error"), ("warnings", "Warning"), ("infos", "Note")] {
            for d in st[kind] as? [[String: Any]] ?? [] {
                let code = d["code"] as? String ?? ""
                let text = d["message"] as? String ?? d["description"] as? String ?? ""
                messages.append("\(label)\(code.isEmpty ? "" : " \(code)"): \(text)")
            }
        }
        return State(state: st["state"] as? String ?? "UNKNOWN", messages: messages)
    }
}


// MARK: - Automatic signing: certificate, bundle IDs and App Store profiles from the API

enum ForkASCProvisioning {
    static let certIDKey = "fork.asc.certificateID"

    static func normalizedSerial(_ s: String) -> String {
        var t = s.uppercased().filter { $0.isHexDigit }
        while t.hasPrefix("0") && t.count > 1 { t.removeFirst() }
        return t
    }

    /// The serial number of the imported .p12's certificate (hex)
    static func serialOfImportedP12() -> String? {
        guard let p12 = ForkASCAccount.p12 else { return nil }
        let options: [String: Any] = [kSecImportExportPassphrase as String: ForkASCAccount.p12Password]
        var items: CFArray?
        guard SecPKCS12Import(p12 as CFData, options as CFDictionary, &items) == errSecSuccess,
              let list = items as? [[String: Any]], let first = list.first,
              let identityRef = first[kSecImportItemIdentity as String] else { return nil }
        let identity = identityRef as! SecIdentity
        var cert: SecCertificate?
        guard SecIdentityCopyCertificate(identity, &cert) == errSecSuccess, let cert,
              let serial = SecCertificateCopySerialNumberData(cert, nil) as Data? else { return nil }
        return normalizedSerial(serial.map { String(format: "%02X", $0) }.joined())
    }

    /// The App Store Connect ID of the distribution certificate Nyxian signs with
    static func certificateID() async throws -> String {
        guard ForkASCAccount.p12 != nil else {
            throw ForkASCError.message("No distribution certificate: import your .p12 or tap Create Distribution Certificate.")
        }
        let json = try await ForkASCAPI.request("GET", "/v1/certificates?filter[certificateType]=DISTRIBUTION,IOS_DISTRIBUTION&limit=200&fields[certificates]=serialNumber,name,certificateType")
        let data = json["data"] as? [[String: Any]] ?? []
        if let serial = serialOfImportedP12() {
            for c in data {
                let attrs = c["attributes"] as? [String: Any] ?? [:]
                if normalizedSerial(attrs["serialNumber"] as? String ?? "") == serial, let id = c["id"] as? String {
                    UserDefaults.standard.set(id, forKey: certIDKey)
                    return id
                }
            }
            throw ForkASCError.message("Your .p12 is not one of this account's distribution certificates (it may be revoked, or from another team).")
        }
        /* a .p12 Nyxian made itself (iOS cannot read its serial back): the ID kept when it was created */
        if let saved = UserDefaults.standard.string(forKey: certIDKey), data.contains(where: { ($0["id"] as? String) == saved }) {
            return saved
        }
        throw ForkASCError.message("The certificate in the Keychain could not be matched to App Store Connect; check the .p12 password.")
    }

    /// A new Apple Distribution certificate: the key is made here and never leaves the device
    static func createCertificate() async throws -> String {
        guard let csr = ZSigner.makeCSR(withCommonName: "Apple Distribution") as? [String: Any],
              let csrText = csr["csr"] as? String, let keyPEM = csr["key"] as? Data else {
            throw ForkASCError.message("Could not make the key and its signing request.")
        }
        let json = try await ForkASCAPI.request("POST", "/v1/certificates", body: [
            "data": ["type": "certificates", "attributes": ["csrContent": csrText, "certificateType": "DISTRIBUTION"]]
        ])
        guard let item = json["data"] as? [String: Any], let id = item["id"] as? String,
              let attrs = item["attributes"] as? [String: Any],
              let content = attrs["certificateContent"] as? String, let der = Data(base64Encoded: content) else {
            throw ForkASCError.message("App Store Connect did not return the certificate.")
        }
        let password = UUID().uuidString
        guard let p12 = ZSigner.makeP12(withCertificate: der, privateKey: keyPEM, password: password, name: "Apple Distribution") else {
            throw ForkASCError.message("Could not package the certificate as .p12.")
        }
        ForkASCKeychain.set(p12, for: "p12")
        ForkASCAccount.p12Password = password
        UserDefaults.standard.set(id, forKey: certIDKey)
        return id
    }

    /// The bundle ID resource (registered when it does not exist yet)
    static func bundleIDResource(_ identifier: String, name: String) async throws -> String {
        let q = identifier.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? identifier
        let json = try await ForkASCAPI.request("GET", "/v1/bundleIds?filter[identifier]=\(q)&limit=200&fields[bundleIds]=identifier,name,platform")
        for item in json["data"] as? [[String: Any]] ?? [] {
            let attrs = item["attributes"] as? [String: Any] ?? [:]
            if (attrs["identifier"] as? String) == identifier, let id = item["id"] as? String { return id }
        }
        let safeName = name.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }.map(String.init).joined()
        let created = try await ForkASCAPI.request("POST", "/v1/bundleIds", body: [
            "data": ["type": "bundleIds", "attributes": ["identifier": identifier, "name": safeName.isEmpty ? "App" : safeName, "platform": "IOS"]]
        ])
        guard let id = (created["data"] as? [String: Any])?["id"] as? String else {
            throw ForkASCError.message("Could not register \(identifier).")
        }
        return id
    }

    /// Turns on App Groups for a bundle ID (already on: fine)
    static func enableAppGroups(_ bundleResourceID: String) async {
        _ = try? await ForkASCAPI.request("POST", "/v1/bundleIdCapabilities", body: [
            "data": [
                "type": "bundleIdCapabilities",
                "attributes": ["capabilityType": "APP_GROUPS"],
                "relationships": ["bundleId": ["data": ["type": "bundleIds", "id": bundleResourceID]]]
            ]
        ])
    }

    /// What a bundle asks for in its entitlements: iCloud, Push Notifications, App Groups
    struct Requested {
        var iCloud = false
        var containers: [String] = []
        var push = false
        var groups: [String] = []
        var memory = false
        var addressing = false
        var names: [String] {
            (iCloud ? ["iCloud"] : []) + (push ? ["Push Notifications"] : []) + (groups.isEmpty ? [] : ["App Groups"])
                + (memory ? ["Increased Memory Limit"] : []) + (addressing ? ["Extended Virtual Addressing"] : [])
        }
        /// the ones Apple's API turns on (the memory ones only Xcode's signing does)
        var byAPI: [String] {
            (iCloud ? ["iCloud"] : []) + (push ? ["Push Notifications"] : []) + (groups.isEmpty ? [] : ["App Groups"])
        }
    }

    static func requested(_ entitlements: [String: Any]) -> Requested {
        var r = Requested()
        r.containers = entitlements["com.apple.developer.icloud-container-identifiers"] as? [String] ?? []
        r.iCloud = !r.containers.isEmpty || entitlements["com.apple.developer.icloud-services"] != nil || entitlements["com.apple.developer.ubiquity-kvstore-identifier"] != nil
        r.push = entitlements["aps-environment"] != nil
        r.groups = entitlements["com.apple.security.application-groups"] as? [String] ?? []
        r.memory = entitlements["com.apple.developer.kernel.increased-memory-limit"] != nil
        r.addressing = entitlements["com.apple.developer.kernel.extended-virtual-addressing"] != nil
        return r
    }

    /// Turns on, at Apple, only what this bundle asks for (already on: fine)
    static func enableRequested(_ bundleResourceID: String, _ r: Requested) async -> [String] {
        var notes: [String] = []
        func enable(_ type: String, settings: [[String: Any]]? = nil) async {
            var attributes: [String: Any] = ["capabilityType": type]
            if let settings { attributes["settings"] = settings }
            do {
                _ = try await ForkASCAPI.request("POST", "/v1/bundleIdCapabilities", body: [
                    "data": [
                        "type": "bundleIdCapabilities",
                        "attributes": attributes,
                        "relationships": ["bundleId": ["data": ["type": "bundleIds", "id": bundleResourceID]]]
                    ]
                ])
            } catch {
                let text = error.localizedDescription
                /* "already enabled" comes back as a conflict: that is what we want */
                if !text.contains("409") && !text.localizedCaseInsensitiveContains("already") {
                    notes.append("\(type): \(text)")
                }
            }
        }
        if !r.groups.isEmpty { await enable("APP_GROUPS") }
        if r.iCloud { await enable("ICLOUD", settings: [["key": "ICLOUD_VERSION", "options": [["key": "XCODE_6"]]]]) }
        if r.push { await enable("PUSH_NOTIFICATIONS") }
        return notes
    }

    /// What the profile lacks of what the bundle asks for, said the way to fix it
    static func missingInProfile(_ identifier: String, _ r: Requested, profile: Data) -> [String] {
        let ent = (ForkASCProfile.plist(from: profile)?["Entitlements"] as? [String: Any]) ?? [:]
        var notes: [String] = []
        let memoryNames = (r.memory && ent["com.apple.developer.kernel.increased-memory-limit"] == nil ? ["Increased Memory Limit"] : [])
            + (r.addressing && ent["com.apple.developer.kernel.extended-virtual-addressing"] == nil ? ["Extended Virtual Addressing"] : [])
        if !memoryNames.isEmpty {
            notes.append("\(identifier): the profile has no \(memoryNames.joined(separator: " / ")). Apple's App Store Connect API cannot turn these on (it refuses them): Xcode on Mac does it when it signs, or turn it on once for the App ID at developer.apple.com (or with GetMoreRam), then Upload again.")
        }
        if r.push && ent["aps-environment"] == nil {
            notes.append("\(identifier): the profile has no Push Notifications yet; tap Upload again in a minute (Apple turns it on for the App ID first).")
        }
        if r.iCloud {
            let have = ent["com.apple.developer.icloud-container-identifiers"] as? [String] ?? []
            let missing = r.containers.filter { !have.contains($0) }
            if !missing.isEmpty {
                notes.append("\(identifier): iCloud is on, but the container \(missing.joined(separator: ", ")) is not assigned. The API cannot make containers: at developer.apple.com › Identifiers › iCloud Containers create it (once), then \(identifier) › iCloud › Configure › tick it; Upload again.")
            }
        }
        return notes
    }

    /// Bundle IDs registered and their capabilities on, for Xcode on Mac (Xcode then makes the profiles)
    static func prepareForXcode(app: NXProject, appEntitlements: [String: Any], extensions: [(id: String, name: String, entitlements: [String: Any])],
                                progress: @escaping (String) -> Void) async -> [String] {
        var notes: [String] = []
        let appID = app.projectConfig.bundleid ?? ""
        let appName = app.projectConfig.displayName ?? appID
        var all: [(id: String, name: String, entitlements: [String: Any])] = [(appID, appName, appEntitlements)]
        all += extensions
        for b in all {
            let r = requested(b.entitlements)
            if r.names.isEmpty { continue }
            if r.memory || r.addressing {
                let kinds = (r.memory ? ["Increased Memory Limit"] : []) + (r.addressing ? ["Extended Virtual Addressing"] : [])
                notes.append("\(b.id): \(kinds.joined(separator: " and ")) — Xcode's automatic signing turns it on for the App ID (Apple's API cannot).")
            }
            if r.byAPI.isEmpty { continue }
            progress("Turning on \(r.byAPI.joined(separator: ", ")) for \(b.id)…")
            do {
                let resource = try await bundleIDResource(b.id, name: b.name)
                notes += await enableRequested(resource, r)
                notes.append("\(b.id): \(r.byAPI.joined(separator: ", ")) on at Apple.")
                if r.iCloud && !r.containers.isEmpty {
                    notes.append("\(b.id): iCloud container \(r.containers.joined(separator: ", ")) — if it does not exist yet, create it at developer.apple.com › Identifiers › iCloud Containers (the API cannot); Xcode assigns it.")
                }
            } catch {
                notes.append("\(b.id): \(error.localizedDescription)")
            }
        }
        return notes
    }

    /// A fresh App Store profile for the bundle ID with the certificate (replaces the one Nyxian made before)
    static func profile(identifier: String, bundleResourceID: String, certificateID: String) async throws -> Data {
        let name = "App Store \(identifier)"
        let q = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? name
        let existing = try await ForkASCAPI.request("GET", "/v1/profiles?filter[name]=\(q)&limit=50&fields[profiles]=name")
        for item in existing["data"] as? [[String: Any]] ?? [] {
            if let id = item["id"] as? String, ((item["attributes"] as? [String: Any])?["name"] as? String) == name {
                _ = try? await ForkASCAPI.request("DELETE", "/v1/profiles/\(id)")
            }
        }
        let json = try await ForkASCAPI.request("POST", "/v1/profiles", body: [
            "data": [
                "type": "profiles",
                "attributes": ["name": name, "profileType": "IOS_APP_STORE"],
                "relationships": [
                    "bundleId": ["data": ["type": "bundleIds", "id": bundleResourceID]],
                    "certificates": ["data": [["type": "certificates", "id": certificateID]]]
                ]
            ]
        ])
        guard let attrs = (json["data"] as? [String: Any])?["attributes"] as? [String: Any],
              let content = attrs["profileContent"] as? String, let data = Data(base64Encoded: content) else {
            throw ForkASCError.message("App Store Connect did not return the profile for \(identifier).")
        }
        try? FileManager.default.createDirectory(at: ForkASCProfile.folder, withIntermediateDirectories: true)
        try? data.write(to: ForkASCProfile.folder.appendingPathComponent("\(identifier).mobileprovision"), options: .atomic)
        return data
    }

    /// App Groups the app declares (Nyxian writes them into its Info.plist)
    static func appGroups(_ info: ForkASCIPAInfo) -> [String] {
        guard let d = try? Data(contentsOf: info.appFolder.appendingPathComponent("Info.plist")),
              let p = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any] else { return [] }
        return p["NXApplicationGroups"] as? [String] ?? []
    }

    /// Bundle IDs, App Groups and one App Store profile per bundle (app and each extension)
    static func prepare(_ info: ForkASCIPAInfo, progress: @escaping (String) -> Void) async throws -> (profiles: [String: Data], notes: [String]) {
        progress("Checking the distribution certificate…")
        let certID = try await certificateID()
        let groups = appGroups(info)
        var profiles: [String: Data] = [:]
        var notes: [String] = []
        for identifier in ForkASCPipeline.bundleIDs(info) {
            progress("Bundle ID \(identifier)…")
            let label = identifier == info.bundleID ? info.name : "\(info.name) \(identifier.components(separatedBy: ".").last ?? "")"
            let resource = try await bundleIDResource(identifier, name: label)
            if !groups.isEmpty { await enableAppGroups(resource) }
            /* 1.3.0: iCloud and Push only for the bundles whose signature asks for them */
            var asked = Requested()
            if let bundle = ForkASCPipeline.bundleURL(info, identifier: identifier),
               let exe = ForkPreflight.readPlist(bundle.appendingPathComponent("Info.plist"))["CFBundleExecutable"] as? String,
               let mach = ForkMachO(url: bundle.appendingPathComponent(exe)) {
                asked = requested(mach.entitlements)
                asked.groups = []
                if !asked.byAPI.isEmpty {
                    progress("Turning on \(asked.byAPI.joined(separator: ", ")) for \(identifier)…")
                    notes += await enableRequested(resource, asked)
                }
            }
            progress("App Store profile for \(identifier)…")
            let data = try await profile(identifier: identifier, bundleResourceID: resource, certificateID: certID)
            profiles[identifier] = data
            notes += missingInProfile(identifier, asked, profile: data)
            let ent = (ForkASCProfile.plist(from: data)?["Entitlements"] as? [String: Any]) ?? [:]
            let inProfile = ent["com.apple.security.application-groups"] as? [String] ?? []
            let missing = groups.filter { !inProfile.contains($0) }
            if !missing.isEmpty {
                notes.append("\(identifier): the profile has no App Group \(missing.joined(separator: ", ")). At developer.apple.com › Identifiers › App Groups create it (once), then open \(identifier) › App Groups › Configure and tick it; tap Upload again so Nyxian makes the profile anew. Until then the app and its widget cannot share data.")
            }
        }
        return (profiles, notes)
    }
}

// MARK: - App icon: Assets.car from Apple's actool on a Mac (GitHub Actions)

enum ForkASCIconCompiler {
    static let releaseTag = "asset-catalog"
    /* 1.3.2: the icon and Assets.car go through the private repository; only the workflow runs in the public one */
    static var storage: String { ForkAboutViewController.backupRepository }
    static let workflow = "ios-assets.yml"
    /* the workflow file is on the fork's main branch once merged; until then on this branch */
    static let refs: [String] = [ForkWheelBuilder.branch, "app-intents-2.4.0"]

    struct ProjectIcon {
        let project: NXProject
        let name: String
        var compiled: Bool { ForkAssetCatalog.isCurrent(project.url as URL) }
    }

    static func projects() -> [ProjectIcon] {
        let fm = FileManager.default
        let root = ForkEmbeddedExtensions.projectsURL
        let items = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return items.compactMap { url -> ProjectIcon? in
            guard fm.fileExists(atPath: ForkAssetCatalog.iconURL(url).path),
                  fm.fileExists(atPath: url.appendingPathComponent("Config/Project.plist").path),
                  let project = NXProject(url: url) else { return nil }
            return ProjectIcon(project: project, name: project.projectConfig.displayName ?? url.lastPathComponent)
        }.sorted { $0.name < $1.name }
    }

    private static func github(_ urlText: String, method: String = "GET", body: Data? = nil, contentType: String = "application/json", accept: String = "application/vnd.github+json") async throws -> (Data, Int) {
        guard let token = ForkWheelBuilder.token else {
            throw ForkASCError.message("Add your GitHub token in Settings › Toolchain › iOS Builds (it needs \"Contents: Read and write\" on \(storage) and \"Actions: Read and write\" on \(ForkWheelBuilder.repository)).")
        }
        guard let url = URL(string: urlText) else { throw ForkASCError.message("Bad URL") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 120
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(accept, forHTTPHeaderField: "Accept")
        req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if let body {
            req.httpBody = body
            req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private static func json(_ data: Data) -> [String: Any] {
        ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    private static func explain(_ status: Int, _ data: Data, _ what: String) -> ForkASCError {
        var text = "\(what) (GitHub \(status))"
        if status == 401 { text += ": the token is not valid (or expired)." }
        if status == 403 || status == 404 { text += ": the token needs \"Contents: Read and write\" on \(storage) and \"Actions: Read and write\" on \(ForkWheelBuilder.repository)." }
        if let m = json(data)["message"] as? String { text += "\n\(m)" }
        return ForkASCError.message(text)
    }

    private static func releaseID() async throws -> Int {
        let api = "https://api.github.com/repos/\(storage)/releases"
        let (data, status) = try await github("\(api)/tags/\(releaseTag)")
        if status == 200, let id = json(data)["id"] as? Int { return id }
        let body = try JSONSerialization.data(withJSONObject: [
            "tag_name": releaseTag, "name": "Asset catalogs", "prerelease": true,
            "body": "Temporary files of Settings › App Store Connect › App Icon: an icon goes up as <request>.png, comes back compiled by actool as <request>.zip, and both are removed."
        ])
        let (created, createdStatus) = try await github(api, method: "POST", body: body)
        guard createdStatus == 201, let id = json(created)["id"] as? Int else { throw explain(createdStatus, created, "Could not create the asset-catalog release") }
        return id
    }

    /* 1.8.0: Set App Icon… compiles Assets.car by itself, in the background (one at a time per project) */
    private static var autoTasks: [String: Task<Void, Never>] = [:]

    /// Starts compiling a project's new icon into Assets.car; `done` gets nil when it worked, else why not
    @MainActor
    static func autoCompile(_ project: NXProject, done: @escaping @MainActor (String?) -> Void) {
        guard ForkWheelBuilder.token != nil else {
            done("Assets.car was not compiled: add your GitHub token in Settings › Toolchain › iOS Builds, then App Store Connect › App Icon.")
            return
        }
        /* 1.17.0: the same icon already compiled: nothing to send */
        if ForkAssetCatalog.isCurrent(project.url as URL) {
            lastMachine = "already compiled"
            done(nil)
            return
        }
        let key = (project.url as URL).standardizedFileURL.path
        autoTasks[key]?.cancel()
        let name = project.projectConfig.displayName ?? (project.url as URL).lastPathComponent
        let item = ProjectIcon(project: project, name: name)
        autoTasks[key] = Task { @MainActor in
            do {
                try await compile(item) { _ in }
                if !Task.isCancelled { done(nil) }
            } catch is CancellationError {
                /* a newer icon replaced this one */
            } catch {
                if !Task.isCancelled { done(error.localizedDescription) }
            }
            if !Task.isCancelled { autoTasks[key] = nil }
        }
    }

    /// 1.17.0: which Mac compiled the last icon ("your Mac (...)" / "GitHub's Mac (...)")
    @MainActor static var lastMachine: String = ""

    static func isCompiling(_ project: NXProject) -> Bool {
        autoTasks[(project.url as URL).standardizedFileURL.path] != nil
    }

    /// Sends Config/AppIcon.png to the Mac, waits for Assets.car and keeps it in Config/AssetCatalog
    static func compile(_ item: ProjectIcon, progress: @escaping (String) -> Void) async throws {
        let projectURL = item.project.url as URL
        let iconURL = ForkAssetCatalog.iconURL(projectURL)
        guard let png = try? Data(contentsOf: iconURL), let hash = ForkAssetCatalog.sha256(of: iconURL) else {
            throw ForkASCError.message("\(item.name) has no Config/AppIcon.png.")
        }
        let request = UUID().uuidString
        progress("Uploading the icon…")
        let release = try await releaseID()
        let upload = "https://uploads.github.com/repos/\(storage)/releases/\(release)/assets?name=\(request).png"
        let (upData, upStatus) = try await github(upload, method: "POST", body: png, contentType: "image/png")
        guard upStatus == 201 else { throw explain(upStatus, upData, "Could not upload the icon") }

        let minimum = (item.project.projectConfig.infoDictionary?["MinimumOSVersion"] as? String) ?? "17.0"
        progress("Starting actool on the Mac…")
        var started = false
        var lastError: ForkASCError?
        for ref in refs {
            let body = try JSONSerialization.data(withJSONObject: ["ref": ref, "inputs": ["request": request, "minimum": minimum]])
            let (d, st) = try await github("https://api.github.com/repos/\(ForkWheelBuilder.repository)/actions/workflows/\(workflow)/dispatches", method: "POST", body: body)
            if st == 204 { started = true; break }
            if st == 404 || st == 422 {
                /* GitHub dispatches a workflow only when its file is on the default branch */
                lastError = ForkASCError.message("GitHub did not find the iOS Asset Catalog workflow (\(st)). It has to be on the repository's default branch (\(ForkWheelBuilder.branch)): merge the branch that adds .github/workflows/\(workflow) there, then try again. (A token without \"Actions: Read and write\" gets the same answer.)")
                continue
            }
            lastError = explain(st, d, "Could not start the iOS Asset Catalog workflow")
        }
        guard started else { throw lastError ?? ForkASCError.message("Could not start the workflow.") }

        /* the answer: <request>.zip on the same release (a Mac takes a few minutes) */
        let deadline = Date().addingTimeInterval(20 * 60)
        var download: URL?
        var assetID: Int?
        while download == nil && Date() < deadline {
            /* 1.17.0: every 4 s (your Mac answers in seconds; a reused icon at once) */
            try await Task.sleep(nanoseconds: 4_000_000_000)
            progress("Waiting for actool on the Mac…")
            let (d, st) = try await github("https://api.github.com/repos/\(storage)/releases/\(release)/assets?per_page=100")
            guard st == 200, let assets = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] else { continue }
            /* 1.17.0: the Mac could not compile it: its reason, at once */
            if let e = assets.first(where: { ($0["name"] as? String) == "\(request)-error.txt" }), let eid = e["id"] as? Int {
                let (ed, _) = try await github("https://api.github.com/repos/\(storage)/releases/assets/\(eid)", accept: "application/octet-stream")
                _ = try? await github("https://api.github.com/repos/\(storage)/releases/assets/\(eid)", method: "DELETE")
                let reason = String(decoding: ed, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
                throw ForkASCError.message(reason.isEmpty ? "actool failed on the Mac: see the iOS Asset Catalog run on GitHub." : reason)
            }
            if let a = assets.first(where: { ($0["name"] as? String) == "\(request).zip" }), let id = a["id"] as? Int {
                /* a private repository's asset comes through the API with the token */
                download = URL(string: "https://api.github.com/repos/\(storage)/releases/assets/\(id)")
                assetID = id
            }
        }
        guard let download else {
            throw ForkASCError.message("actool did not answer in 20 minutes: see the iOS Asset Catalog workflow on GitHub.")
        }
        progress("Downloading Assets.car…")
        let (zipData, zipStatus) = try await github(download.absoluteString, accept: "application/octet-stream")
        guard zipStatus == 200 else { throw ForkASCError.message("Could not download the compiled catalog (GitHub \(zipStatus)).") }
        let fm = FileManager.default
        let tmp = ForkASCPipeline.workRoot().appendingPathComponent("icon-\(request)", isDirectory: true)
        try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        let zipURL = tmp.appendingPathComponent("catalog.zip")
        try zipData.write(to: zipURL)
        let out = tmp.appendingPathComponent("out", isDirectory: true)
        guard unzipArchiveAtPath(zipURL.path, out.path),
              fm.fileExists(atPath: out.appendingPathComponent("Assets.car").path) else {
            throw ForkASCError.message("The answer from the Mac has no Assets.car.")
        }
        /* 1.17.0: which Mac compiled it */
        let machineURL = out.appendingPathComponent("machine.txt")
        if let machine = try? String(contentsOf: machineURL, encoding: .utf8) {
            let text = machine.trimmingCharacters(in: .whitespacesAndNewlines)
            await MainActor.run { lastMachine = text }
            try? fm.removeItem(at: machineURL)
        }
        let dest = ForkAssetCatalog.folder(projectURL)
        try? fm.removeItem(at: dest)
        try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.copyItem(at: out, to: dest)
        try Data((hash + "\n").utf8).write(to: dest.appendingPathComponent("source.sha256"))
        try? fm.removeItem(at: tmp)
        if let assetID {
            _ = try? await github("https://api.github.com/repos/\(storage)/releases/assets/\(assetID)", method: "DELETE")
        }
    }
}

// MARK: - Settings › App Store Connect

@objc(ForkAppStoreConnectViewController)
class ForkAppStoreConnectViewController: UITableViewController, UIDocumentPickerDelegate, UITextFieldDelegate {

    private enum Pick { case p8, p12, profile, ipa }
    private var picking: Pick = .ipa

    private var status: String = ""
    private var statusMessages: [String] = []
    private var lastUploadID: String? = UserDefaults.standard.string(forKey: "fork.asc.lastUpload")
    private var busy = false
    private var pollTask: Task<Void, Never>?
    private var icons: [ForkASCIconCompiler.ProjectIcon] = []
    private var iconBusy: String?

    /// Sections
    /* 1.10.0: Xcode on Mac first */
    private let sXcode = 0, sAccount = 1, sSigning = 2, sIcon = 3, sUpload = 4, sStatus = 5, sRecent = 6, sActive = 7
    /* 1.19.0: the app this window is sending or following (its Last Upload, Refresh State, Cancel) */
    private var myBundleID: String?
    private var myJob: ForkXcodeOnMac.Pending? {
        if let id = myBundleID { return ForkXcodeOnMac.pending(for: id) }
        return ForkXcodeOnMac.pending
    }
    /* 1.19.0: every upload on its way (and the ones that ended here), as the table was last told */
    private enum ActiveRow { case running(ForkXcodeOnMac.Pending), done(ForkXcodeOnMac.Finished) }
    private var shownActive: [ActiveRow] = []
    private var activeRows: [ActiveRow] {
        ForkXcodeOnMac.pendings.reversed().map { ActiveRow.running($0) } + ForkXcodeOnMac.finished.map { ActiveRow.done($0) }
    }
    private var reloadQueued = false
    @objc private func uploadsChanged() {
        guard !reloadQueued else { return }
        reloadQueued = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self else { return }
            self.reloadQueued = false
            guard self.isViewLoaded, self.tableView.numberOfSections > self.sActive else { return }
            self.tableView.reloadData()
            if self.pinnedToBottom { self.scrollToStatus() }
        }
    }
    /// 1.19.0: uploads on their way that no window follows (sent before Nyxian closed): followed here
    private func followOthers() {
        for job in ForkXcodeOnMac.pendings where !ForkXcodeOnMac.isFollowed(job.request) && job.bundleID != myBundleID {
            Task.detached {
                _ = try? await ForkXcodeOnMac.wait(for: job) { _ in }
            }
        }
    }
    /* 1.18.0: the last App Store (Xcode) runs, read from GitHub */
    private var recentUploads: [ForkXcodeOnMac.RecentUpload] = []
    private var recentLoaded = false

    private func loadRecentUploads() {
        Task { [weak self] in
            let list = await ForkXcodeOnMac.recentUploads()
            await MainActor.run {
                guard let self else { return }
                self.recentUploads = list
                self.recentLoaded = true
                if self.tableView.numberOfSections > self.sRecent {
                    self.tableView.reloadSections(IndexSet(integer: self.sRecent), with: .none)
                }
            }
        }
    }
    private var xcodeApps: [NXProject] = []
    private var preflightOnly = false

    /* 1.11.0: projects list › hold a project › Subir a Connect: Preflight, then Xcode → App Store Connect */
    @objc var uploadOnAppear: NXProject?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard let project = uploadOnAppear else { return }
        uploadOnAppear = nil
        pinnedToBottom = true
        let path = (project.url as URL).standardizedFileURL.path
        guard let app = ForkXcodeOnMac.apps().first(where: { ($0.url as URL).standardizedFileURL.path == path }) else {
            alert("Subir a Connect", "\(project.projectConfig.displayName ?? "This project") is not an app Xcode on Mac can upload (an extension goes inside its app: upload the app).")
            return
        }
        preflightProject(app, then: .upload, straightWhenClean: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "App Store Connect"
        tableView.keyboardDismissMode = .onDrag
        /* 1.11.0: opened on its own (Subir a Connect): a Done button */
        if navigationController?.viewControllers.first === self, presentingViewController != nil {
            navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        }
        /* 1.9.0: TestFlight Testers: who is in each TestFlight group, without App Store Connect's web */
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "TestFlight", image: UIImage(systemName: "person.2.badge.plus"), primaryAction: UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(ForkTestFlightAppsViewController(style: .insetGrouped), animated: true)
        })
        /* 1.6.0: an upload sent to Xcode before Nyxian was closed or updated */
        restoreXcodeStatus()
        /* 1.19.0: every upload's progress, whichever window sent it */
        NotificationCenter.default.addObserver(self, selector: #selector(uploadsChanged), name: ForkXcodeOnMac.changedNotification, object: nil)
        icons = ForkASCIconCompiler.projects()
        xcodeApps = ForkXcodeOnMac.apps()
        /* 1.5.0: export compliance NO in every app that says nothing (your rule for all your apps) */
        xcodeApps.forEach { ForkPreflight.ensureEncryptionExempt($0) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        icons = ForkASCIconCompiler.projects()
        xcodeApps = ForkXcodeOnMac.apps()
        /* 1.5.0: export compliance NO in every app that says nothing (your rule for all your apps) */
        xcodeApps.forEach { ForkPreflight.ensureEncryptionExempt($0) }
        tableView.reloadData()
        loadRecentUploads()
        followOthers()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent { pollTask?.cancel() }
    }

    // MARK: table

    override func numberOfSections(in tableView: UITableView) -> Int { 8 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case sAccount: return 4
        case sSigning: return 4 + ForkASCProfile.all().count
        case sIcon: return max(icons.count, 1)
        case sXcode: return 1 + max(xcodeApps.count, 1)
        case sUpload: return 2
        case sRecent: return max(recentUploads.count, 1)
        case sActive:
            shownActive = activeRows
            return max(shownActive.count, 1)
        default:
            /* 1.17.2: the rows are drawn with this same count, even if the upload ends meanwhile */
            shownCancelRows = cancelRows
            shownMessages = statusMessages
            return 2 + shownCancelRows + shownMessages.count
        }
    }

    /// 1.17.2: what the table was last told (cancelRows changes by itself when the Mac's answer arrives)
    private var shownCancelRows: Int = 0
    private var shownMessages: [String] = []

    /// 1.7.0: one row (Cancel This Upload) while an upload sent to Xcode is on its way
    /* 1.16.0: also while an upload is still in Preflight (before it reaches GitHub) */
    private var cancelRows: Int { (myJob != nil || Self.preflighting != nil) ? 1 : 0 }

    /// 1.16.0: the upload in Preflight right now (bundle ID, what it is doing), shared by every window
    private static var preflighting: (bundleID: String, name: String, stage: String)? {
        guard let p = stage, inFlight[p.bundleID] == p.token else { return nil }
        return (p.bundleID, p.name, p.text)
    }
    nonisolated(unsafe) private static var stage: (bundleID: String, token: UUID, name: String, text: String)?

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case sXcode: return "Xcode on Mac (recommended)"
        case sAccount: return "API Key"
        case sSigning: return "Distribution Signing"
        case sIcon: return "App Icon (Assets.car)"
        case sUpload: return "Upload .ipa Directly"
        case sRecent: return "Recent Uploads"
        case sActive: return "Uploads in Progress"
        default: return "Last Upload"
        }
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case sAccount:
            return "Make the key in App Store Connect › Users and Access › Integrations › App Store Connect API (role Admin: it also makes certificates and profiles). The .p8 can be downloaded once; its file name AuthKey_<Key ID>.p8 fills the Key ID. The key stays in this device's Keychain."
        case sSigning:
            return "Automatic: with the API key Nyxian registers the bundle IDs (the app and each widget), turns on App Groups and makes one App Store profile per bundle ID with your distribution certificate, each time you upload. Import your Apple Distribution .p12, or create a certificate here (its private key is made on this device and stays in the Keychain). App Groups themselves are created once at developer.apple.com; Nyxian says when a profile lacks one. Imported profiles are used when you choose to."
        case sIcon:
            return "The App Store wants the icon in an asset catalog, which only Apple's actool writes, on a Mac. Nyxian sends the project's Config/AppIcon.png to the iOS Asset Catalog workflow (your Mac, or GitHub's) and keeps Assets.car in Config/AssetCatalog; every Export then puts it in the app. Needs the GitHub token of Settings › Toolchain › iOS Builds with \"Contents: Read and write\" on \(ForkASCIconCompiler.storage), like Xcode on Mac. The PNG only goes through that private repository and is removed after."
        case sXcode:
            return "Tap an app: Preflight checks what would go to Apple and fixes what it can, then its project and the widgets its Export embeds go to Apple's Xcode on your Mac (GitHub's when yours is off), which builds, signs (automatic, with your API key) and uploads it. The build is Xcode's own, nothing written in its place. Once, in the repository's Settings › Secrets › Actions: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (the .p8 text) and APPLE_TEAM_ID if Team ID is empty. The GitHub token needs \"Contents: Read and write\" on \(ForkXcodeOnMac.privateRepository): the projects only go through that private repository."
        case sUpload:
            return "An .ipa built by Nyxian has no DTXcode / DTSDKBuild (ITMS-90534): Apple asks for apps built with Xcode, so this upload is for builds made elsewhere, or to try. Preflight .ipa shows what Apple will likely answer. Pick an .ipa (an Export from Nyxian, saved to Files). Nyxian signs it for the App Store, the app and each widget with its own profile, then uploads it with Apple's Build Uploads API. The build shows in App Store Connect and TestFlight after Apple processes it (minutes)."
        default:
            return nil
        }
    }

    /// 1.18.0: one row of Recent Uploads
    /// 1.19.0: one upload on its way (which app, where Xcode is) or one that ended here
    private func activeCell(_ row: Int) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.textLabel?.numberOfLines = 0
        cell.detailTextLabel?.numberOfLines = 0
        cell.detailTextLabel?.textColor = .secondaryLabel
        guard shownActive.indices.contains(row) else {
            cell.textLabel?.text = "No uploads on their way"
            cell.textLabel?.textColor = .secondaryLabel
            cell.selectionStyle = .none
            return cell
        }
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short
        switch shownActive[row] {
        case .running(let job):
            cell.imageView?.image = UIImage(systemName: "hammer.circle.fill")
            cell.imageView?.tintColor = .systemOrange
            cell.textLabel?.text = "\(job.name) \(job.version) (\(job.build)) · sent at \(f.string(from: job.started))"
            cell.detailTextLabel?.text = ForkXcodeOnMac.live[job.request] ?? job.lastStatus ?? "Waiting for a Mac…"
        case .done(let end):
            cell.imageView?.image = UIImage(systemName: end.ok ? "checkmark.circle.fill" : "xmark.circle.fill")
            cell.imageView?.tintColor = end.ok ? .systemGreen : .systemRed
            cell.textLabel?.text = "\(end.name) · \(f.string(from: end.date))"
            cell.detailTextLabel?.text = end.text
        }
        return cell
    }

    private func activeTapped(_ row: Int, at indexPath: IndexPath) {
        guard shownActive.indices.contains(row) else { return }
        switch shownActive[row] {
        case .running(let job):
            let a = UIAlertController(title: "\(job.name) \(job.version) (\(job.build))",
                                      message: ForkXcodeOnMac.live[job.request] ?? job.lastStatus, preferredStyle: .actionSheet)
            a.addAction(UIAlertAction(title: "Open on GitHub", style: .default) { _ in
                if let url = URL(string: "https://github.com/\(ForkXcodeOnMac.workflowRepository)/actions/workflows/\(ForkXcodeOnMac.workflow)") {
                    UIApplication.shared.open(url)
                }
            })
            a.addAction(UIAlertAction(title: "Cancel This Upload", style: .destructive) { _ in self.confirmCancel(job) })
            a.addAction(UIAlertAction(title: "Close", style: .cancel))
            if let pop = a.popoverPresentationController, let cell = tableView.cellForRow(at: indexPath) {
                pop.sourceView = cell
                pop.sourceRect = cell.bounds
            }
            present(a, animated: true)
        case .done(let end):
            ForkXcodeOnMac.finished.removeAll { $0.request == end.request }
            tableView.reloadData()
        }
    }

    private func recentCell(_ row: Int) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        guard recentUploads.indices.contains(row) else {
            cell.textLabel?.text = recentLoaded ? "No uploads yet (or GitHub could not be read)" : "Reading GitHub…"
            cell.textLabel?.textColor = .secondaryLabel
            cell.selectionStyle = .none
            return cell
        }
        let u = recentUploads[row]
        let look: (String, String, UIColor)
        switch u.result {
        case "ok": look = ("Uploaded", "checkmark.circle.fill", .systemGreen)
        case "failed": look = ("Failed", "xmark.circle.fill", .systemRed)
        case "cut": look = ("Cut off", "bolt.horizontal.circle.fill", .systemYellow)
        case "cancelled": look = ("Cancelled", "minus.circle.fill", .systemGray)
        case "queued": look = ("Waiting for a Mac", "clock.fill", .systemGray)
        default: look = ("Running", "hammer.circle.fill", .systemOrange)
        }
        cell.imageView?.image = UIImage(systemName: look.1)
        cell.imageView?.tintColor = look.2
        cell.textLabel?.text = (u.app.isEmpty ? "Upload" : u.app) + " · " + look.0
        cell.textLabel?.numberOfLines = 2
        var lines: [String] = []
        if !u.step.isEmpty {
            let n = u.stepTotal > 0 && u.stepIndex > 0 ? " (\(u.stepIndex)/\(u.stepTotal))" : ""
            switch u.result {
            case "failed": lines.append("Failed at: " + u.step + n)
            case "cut": lines.append("Stopped at: " + u.step + n)
            case "ok": lines.append("Last step: " + u.step + n)
            default: lines.append("At: " + u.step + n)
            }
        }
        var when: [String] = []
        if let s = u.started {
            let f = RelativeDateTimeFormatter()
            f.unitsStyle = .short
            when.append(f.localizedString(for: s, relativeTo: Date()))
            let secs = Int((u.ended ?? Date()).timeIntervalSince(s))
            if secs > 0 { when.append(secs >= 3600 ? "\(secs / 3600) h \((secs % 3600) / 60) min" : "\(max(1, secs / 60)) min") }
        }
        if !when.isEmpty { lines.append(when.joined(separator: " · ")) }
        cell.detailTextLabel?.text = lines.joined(separator: "\n")
        cell.detailTextLabel?.numberOfLines = 0
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.accessoryType = u.url == nil ? .none : .disclosureIndicator
        return cell
    }

    private func valueCell(_ title: String, _ value: String, symbol: String, accessory: Bool = true) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
        cell.textLabel?.text = title
        cell.detailTextLabel?.text = value
        cell.imageView?.image = UIImage(systemName: symbol)
        cell.accessoryType = accessory ? .disclosureIndicator : .none
        return cell
    }

    private func actionCell(_ title: String, symbol: String, enabled: Bool = true) -> UITableViewCell {
        let c = valueCell(title, "", symbol: symbol, accessory: false)
        c.textLabel?.textColor = enabled ? .systemBlue : .secondaryLabel
        return c
    }

    private func fieldCell(_ placeholder: String, text: String, tag: Int, secure: Bool = false) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none
        let field = UITextField()
        field.placeholder = placeholder
        field.text = text
        field.tag = tag
        field.isSecureTextEntry = secure
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.clearButtonMode = .whileEditing
        field.delegate = self
        field.addTarget(self, action: #selector(fieldChanged(_:)), for: .editingChanged)
        field.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(field)
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.leadingAnchor),
            field.trailingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.trailingAnchor),
            field.topAnchor.constraint(equalTo: cell.contentView.topAnchor, constant: 11),
            field.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor, constant: -11)
        ])
        return cell
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = indexPath.row
        switch indexPath.section {
        case sAccount:
            switch row {
            case 0: return fieldCell("Issuer ID", text: ForkASCAccount.issuerID, tag: 1)
            case 1: return fieldCell("Key ID", text: ForkASCAccount.keyID, tag: 2)
            case 2: return valueCell("Private Key (.p8)", ForkASCAccount.privateKeyPEM == nil ? "Import" : "In Keychain", symbol: "key.fill")
            default: return actionCell("Test Connection", symbol: "checkmark.icloud")
            }
        case sSigning:
            switch row {
            case 0: return valueCell("Certificate (.p12)", ForkASCAccount.p12 == nil ? "Import" : "In Keychain", symbol: "person.badge.key.fill")
            case 1: return fieldCell("Certificate password", text: ForkASCAccount.p12Password, tag: 3, secure: true)
            case 2: return actionCell("Create Distribution Certificate", symbol: "plus.seal", enabled: !busy)
            case 3: return actionCell("Import Provisioning Profile", symbol: "doc.badge.plus")
            default:
                let p = ForkASCProfile.all()[row - 4]
                let kind = p.isAppStore ? "App Store" : "not App Store"
                let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
                cell.textLabel?.text = p.name
                cell.detailTextLabel?.text = "\(p.appIDPattern) · \(kind)\(p.expired ? " · expired" : "")"
                cell.detailTextLabel?.textColor = (p.isAppStore && !p.expired) ? .secondaryLabel : .systemOrange
                cell.imageView?.image = UIImage(systemName: "doc.text.fill")
                return cell
            }
        case sIcon:
            guard !icons.isEmpty else {
                let c = valueCell("No project with Config/AppIcon.png", "", symbol: "app.dashed", accessory: false)
                c.textLabel?.textColor = .secondaryLabel
                c.selectionStyle = .none
                return c
            }
            let item = icons[row]
            let state: String
            if iconBusy == item.name { state = "Compiling…" } else { state = item.compiled ? "Compiled" : "Compile" }
            let c = valueCell(item.name, state, symbol: item.compiled ? "checkmark.seal.fill" : "app.badge", accessory: false)
            c.detailTextLabel?.textColor = item.compiled ? .systemGreen : .systemBlue
            return c
        case sXcode:
            if row == 0 { return fieldCell("Team ID (10 characters)", text: ForkXcodeOnMac.teamID, tag: 4) }
            guard !xcodeApps.isEmpty else {
                let c = valueCell("No app projects", "", symbol: "app.dashed", accessory: false)
                c.textLabel?.textColor = .secondaryLabel
                c.selectionStyle = .none
                return c
            }
            let p = xcodeApps[row - 1]
            let (version, build) = ForkPreflight.versions(p)
            let widgets = ForkEmbeddedExtensions.embedded(in: p).count
            let c = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
            c.textLabel?.text = p.projectConfig.displayName ?? (p.url as URL).lastPathComponent
            c.detailTextLabel?.text = "\(p.projectConfig.bundleid ?? "") · \(version) (\(build))\(widgets > 0 ? " · \(widgets) widget\(widgets == 1 ? "" : "s")" : "")"
            c.detailTextLabel?.textColor = .secondaryLabel
            c.imageView?.image = UIImage(systemName: "hammer.circle.fill")
            c.accessoryType = .disclosureIndicator
            return c
        case sRecent:
            return recentCell(row)
        case sActive:
            return activeCell(row)
        case sUpload:
            if row == 1 { return actionCell("Preflight .ipa (no upload)", symbol: "checklist", enabled: !busy) }
            return actionCell(busy ? "Working…" : "Upload .ipa to App Store Connect", symbol: "icloud.and.arrow.up.fill", enabled: !busy)
        default:
            switch row {
            case 0:
                let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
                cell.textLabel?.text = status.isEmpty ? (lastUploadID == nil ? "No upload yet" : "Upload \(lastUploadID ?? "")") : status
                cell.textLabel?.numberOfLines = 0
                cell.selectionStyle = .none
                return cell
            case 1:
                /* 1.6.0: also an upload sent to Xcode (still on its way, or waiting for Apple) */
                return actionCell("Refresh State", symbol: "arrow.clockwise",
                                  enabled: lastUploadID != nil || myJob != nil || savedXcodeStatus != nil)
            case 2 where shownCancelRows == 1:
                let cell = actionCell("Cancel This Upload", symbol: "xmark.octagon", enabled: true)
                cell.textLabel?.textColor = .systemRed
                return cell
            default:
                let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
                let index = row - 2 - shownCancelRows
                cell.textLabel?.text = shownMessages.indices.contains(index) ? shownMessages[index] : ""
                cell.textLabel?.numberOfLines = 0
                cell.textLabel?.font = .preferredFont(forTextStyle: .footnote)
                cell.selectionStyle = .none
                return cell
            }
        }
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        indexPath.section == sSigning && indexPath.row >= 4
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, indexPath.section == sSigning, indexPath.row >= 4 else { return }
        try? FileManager.default.removeItem(at: ForkASCProfile.all()[indexPath.row - 4].url)
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = indexPath.row
        switch indexPath.section {
        case sRecent:
            if recentUploads.indices.contains(row), let url = recentUploads[row].url { UIApplication.shared.open(url) }
        case sActive:
            activeTapped(row, at: indexPath)
        case sAccount:
            if row == 2 { pick(.p8) }
            if row == 3 { testConnection() }
        case sSigning:
            if row == 0 { pick(.p12) }
            if row == 2 && !busy { createCertificate() }
            if row == 3 { pick(.profile) }
        case sIcon:
            if !icons.isEmpty && iconBusy == nil { compileIcon(icons[row]) }
        case sXcode:
            if row > 0 && row <= xcodeApps.count && !busy { xcodeMenu(xcodeApps[row - 1], at: indexPath) }
        case sUpload:
            preflightOnly = row == 1
            if !busy { pick(.ipa) }
        default:
            /* 1.16.0: an upload still in Preflight: Refresh State shows where it is, Cancel stops it */
            if let p = Self.preflighting, myJob?.bundleID != p.bundleID {
                if row == 1 {
                    setStatus("\(p.stage) (working…)", follow: true)
                } else if row == 2, shownCancelRows == 1 {
                    Self.inFlight[p.bundleID] = nil
                    Self.stage = nil
                    busy = false
                    setStatus("\(p.name): upload cancelled during Preflight (nothing was sent to GitHub).", messages: [], follow: true)
                }
                return
            }
            if row == 2, shownCancelRows == 1, let job = myJob {
                confirmCancel(job)
                return
            }
            if row == 1 {
                /* 1.18.0: Recent Uploads read again too */
                loadRecentUploads()
                /* 1.6.0: Xcode first: an upload still on its way, or Apple still processing it */
                if let job = myJob {
                    resumeXcode(job)
                } else if let saved = savedXcodeStatus, saved.waitingForApple {
                    refreshApple(saved)
                } else if let id = lastUploadID {
                    follow(id, once: true)
                } else if let saved = savedXcodeStatus {
                    setStatus(saved.text, messages: saved.messages, follow: true)
                }
            }
        }
    }

    @objc private func fieldChanged(_ field: UITextField) {
        let text = field.text ?? ""
        switch field.tag {
        case 1: ForkASCAccount.issuerID = text; ForkASCAuth.reset()
        case 2: ForkASCAccount.keyID = text; ForkASCAuth.reset()
        case 3: ForkASCAccount.p12Password = text
        case 4: ForkXcodeOnMac.teamID = text
        default: break
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    // MARK: status

    /* 1.14.0: opened by Subir a Connect: the window stays at its bottom (Last Upload, Refresh State,
       Cancel This Upload) on every change, until you scroll it yourself */
    private var pinnedToBottom = false

    private func setStatus(_ text: String, messages: [String]? = nil, follow: Bool = false) {
        status = text
        if let messages { statusMessages = messages }
        tableView.reloadData()
        if follow || pinnedToBottom { scrollToStatus() }
    }

    /// Last Upload, at the bottom: what Xcode on Mac is doing right now (its buttons included)
    private func scrollToStatus() {
        /* 1.16.0: again after the rows got their real heights (the first pass stopped short of Refresh State) */
        for delay in [0.0, 0.35, 0.9] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard delay == 0 || self.pinnedToBottom || self.followPending else { return }
                self.tableView.layoutIfNeeded()
                let last = self.tableView.numberOfSections - 1
                let rows = last >= 0 ? self.tableView.numberOfRows(inSection: last) : 0
                if rows > 0 { self.tableView.scrollToRow(at: IndexPath(row: rows - 1, section: last), at: .bottom, animated: false) }
                self.tableView.layoutIfNeeded()
                let bottom = self.tableView.contentSize.height + self.tableView.adjustedContentInset.bottom - self.tableView.bounds.height
                let top = -self.tableView.adjustedContentInset.top
                self.tableView.setContentOffset(CGPoint(x: 0, y: max(top, bottom)), animated: delay > 0)
            }
        }
        followPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.followPending = false }
    }
    private var followPending = false

    override func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        pinnedToBottom = false
        followPending = false
    }

    private func alert(_ title: String, _ message: String) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }

    // MARK: picking files

    private func pick(_ kind: Pick) {
        picking = kind
        var types: [UTType] = []
        switch kind {
        case .p8: types = [UTType(filenameExtension: "p8")].compactMap { $0 }
        case .p12: types = [UTType.pkcs12, UTType(filenameExtension: "p12")].compactMap { $0 }
        case .profile: types = [UTType(filenameExtension: "mobileprovision")].compactMap { $0 }
        case .ipa: types = [UTType(filenameExtension: "ipa")].compactMap { $0 }
        }
        /* generic types last so the file is never greyed out; the extension is checked after */
        types += [UTType.data, UTType.item]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        let ext = url.pathExtension.lowercased()
        let data = try? Data(contentsOf: url)
        switch picking {
        case .p8:
            guard ext == "p8", let data, let pem = String(data: data, encoding: .utf8), pem.contains("PRIVATE KEY") else {
                alert("Not a .p8 key", "Pick the AuthKey_<Key ID>.p8 file from App Store Connect.")
                return
            }
            ForkASCKeychain.set(Data(pem.utf8), for: "p8")
            if ForkASCAccount.keyID.isEmpty, let id = ForkASCAccount.keyID(fromFileName: url.lastPathComponent) {
                ForkASCAccount.keyID = id
            }
            ForkASCAuth.reset()
            tableView.reloadData()
        case .p12:
            guard ext == "p12" || ext == "pfx", let data else {
                alert("Not a .p12", "Pick your Apple Distribution certificate exported as .p12.")
                return
            }
            ForkASCKeychain.set(data, for: "p12")
            UserDefaults.standard.removeObject(forKey: ForkASCProvisioning.certIDKey)
            tableView.reloadData()
        case .profile:
            guard ext == "mobileprovision", let data, ForkASCProfile.plist(from: data) != nil else {
                alert("Not a provisioning profile", "Pick a .mobileprovision file.")
                return
            }
            let dest = ForkASCProfile.folder.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.createDirectory(at: ForkASCProfile.folder, withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: dest)
            try? data.write(to: dest)
            tableView.reloadData()
            if let p = ForkASCProfile(url: dest), !p.isAppStore {
                alert("Not an App Store profile", "\(p.name) is a development or ad hoc profile; App Store uploads need an App Store Connect distribution profile.")
            }
        case .ipa:
            guard ext == "ipa" else {
                alert("Not an .ipa", "Pick an .ipa file.")
                return
            }
            /* keep our own copy: the picker's goes away */
            let copy = ForkASCPipeline.workRoot().appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.createDirectory(at: ForkASCPipeline.workRoot(), withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: copy)
            try? FileManager.default.copyItem(at: url, to: copy)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                if self.preflightOnly { self.preflightIPA(copy) } else { self.prepareUpload(copy) }
            }
        }
    }

    // MARK: actions

    private func testConnection() {
        setStatus("Testing the connection…", messages: [])
        Task { @MainActor in
            do {
                let apps = try await ForkASCAPI.apps()
                let list = apps.prefix(30).map { "\($0.name) — \($0.bundleID)" }
                setStatus("Connected: \(apps.count) app\(apps.count == 1 ? "" : "s") in App Store Connect.", messages: Array(list))
            } catch {
                setStatus("Could not connect: \(error.localizedDescription)", messages: [])
            }
        }
    }

    private func createCertificate() {
        guard ForkASCAccount.isConfigured else {
            alert("API key needed", "Add your Issuer ID, Key ID and .p8 key first.")
            return
        }
        let ask = UIAlertController(title: "Create a Distribution Certificate?",
                                    message: "Apple allows a few distribution certificates per team. The new one replaces the .p12 in Nyxian's Keychain; its private key is made on this device and only exists here.",
                                    preferredStyle: .alert)
        ask.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        ask.addAction(UIAlertAction(title: "Create", style: .default) { _ in
            self.busy = true
            self.setStatus("Creating the distribution certificate…", messages: [])
            Task { @MainActor in
                do {
                    let id = try await ForkASCProvisioning.createCertificate()
                    self.busy = false
                    self.setStatus("Distribution certificate created (\(id)) and kept in the Keychain.")
                } catch {
                    self.busy = false
                    self.setStatus("Could not create the certificate: \(error.localizedDescription)")
                }
            }
        })
        present(ask, animated: true)
    }

    private func compileIcon(_ item: ForkASCIconCompiler.ProjectIcon) {
        iconBusy = item.name
        setStatus("App icon of \(item.name)…", messages: [])
        Task { @MainActor in
            do {
                try await ForkASCIconCompiler.compile(item) { text in
                    Task { @MainActor in self.setStatus("\(item.name): \(text)") }
                }
                self.iconBusy = nil
                self.icons = ForkASCIconCompiler.projects()
                self.setStatus("\(item.name): Assets.car ready in Config/AssetCatalog. Export the app again to include it.")
            } catch {
                self.iconBusy = nil
                self.setStatus("App icon of \(item.name): \(error.localizedDescription)")
            }
        }
    }

    private func prepareUpload(_ ipa: URL) {
        guard ForkASCAccount.isConfigured else {
            alert("API key needed", "Add your Issuer ID, Key ID and .p8 key first.")
            return
        }
        let info: ForkASCIPAInfo
        do { info = try ForkASCPipeline.inspect(ipa) } catch {
            alert("Cannot read the .ipa", error.localizedDescription)
            return
        }
        var lines: [String] = [info.bundleID]
        if !info.extensions.isEmpty { lines.append("Extensions: \(info.extensions.joined(separator: ", "))") }
        let hasCar = FileManager.default.fileExists(atPath: info.appFolder.appendingPathComponent("Assets.car").path)
        if !hasCar { lines.append("No Assets.car: the App Store will likely refuse the icon (App Icon section above, then Export again).") }
        if ForkASCAccount.p12 == nil { lines.append("No distribution certificate yet: import a .p12 or create one.") }
        let imported = ForkASCPipeline.importedProfiles(info)
        let findings = ForkPreflight.check(ipa: info)
        let errorCount = findings.filter { $0.level == .error }.count
        lines.insert("Preflight: \(errorCount) error\(errorCount == 1 ? "" : "s"), \(findings.filter { $0.level == .warning }.count) warning(s)\(findings.contains { $0.code == "ITMS-90534" } ? " (not built by Xcode: ITMS-90534; Xcode on Mac is the way)" : "").", at: 0)

        let sheet = UIAlertController(title: "\(info.name) \(info.version) (\(info.build))",
                                      message: lines.joined(separator: "\n\n"), preferredStyle: .actionSheet)
        if ForkASCAccount.p12 != nil {
            sheet.addAction(UIAlertAction(title: "Sign (Automatic Profiles) and Upload", style: .default) { _ in self.run(info, mode: .automatic) })
            if imported.missing.isEmpty {
                sheet.addAction(UIAlertAction(title: "Sign (Imported Profiles) and Upload", style: .default) { _ in self.run(info, mode: .imported) })
            }
        }
        sheet.addAction(UIAlertAction(title: "Upload As Is (already signed)", style: .default) { _ in self.run(info, mode: .asIs) })
        sheet.addAction(UIAlertAction(title: "Preflight Report", style: .default) { _ in
            self.showPreflight(title: "Preflight · \(info.name)", note: "What Apple will likely answer for this .ipa. Apple runs more checks when it processes the build.", findings: findings)
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = tableView
            pop.sourceRect = tableView.rectForRow(at: IndexPath(row: 0, section: sUpload))
        }
        present(sheet, animated: true)
    }

    private enum Mode { case automatic, imported, asIs }

    private func run(_ info: ForkASCIPAInfo, mode: Mode) {
        busy = true
        pollTask?.cancel()
        setStatus("Starting…", messages: [])
        Task { @MainActor in
            var notes: [String] = []
            do {
                let ipa: URL
                switch mode {
                case .asIs:
                    ipa = info.ipa
                case .imported:
                    setStatus("Signing for the App Store…")
                    ipa = try await ForkASCPipeline.signForAppStore(info, profiles: ForkASCPipeline.importedProfiles(info).profiles)
                case .automatic:
                    let prepared = try await ForkASCProvisioning.prepare(info) { text in
                        Task { @MainActor in self.setStatus(text) }
                    }
                    notes = prepared.notes
                    setStatus("Signing for the App Store…", messages: notes)
                    ipa = try await ForkASCPipeline.signForAppStore(info, profiles: prepared.profiles)
                }
                let id = try await ForkASCPipeline.upload(ipa, info: info) { fraction, text in
                    Task { @MainActor in self.setStatus("\(text) \(Int(fraction * 100))%") }
                }
                lastUploadID = id
                UserDefaults.standard.set(id, forKey: "fork.asc.lastUpload")
                /* 1.6.0: this upload is the last one now, not the one sent to Xcode */
                UserDefaults.standard.removeObject(forKey: Self.xcodeStatusKey)
                busy = false
                setStatus("Uploaded. Apple is processing the build…", messages: notes)
                follow(id, once: false, extra: notes)
            } catch {
                busy = false
                setStatus("Upload failed: \(error.localizedDescription)", messages: notes)
            }
            try? FileManager.default.removeItem(at: info.workFolder)
        }
    }

    // MARK: Preflight and Xcode on Mac

    private func showPreflight(title: String, note: String, findings: [ForkPreflightFinding],
                               recheck: (() async -> [ForkPreflightFinding])? = nil,
                               action: (title: String, run: () -> Void)? = nil) {
        let vc = ForkPreflightViewController(title: title, note: note, findings: findings, recheck: recheck, action: action)
        present(UINavigationController(rootViewController: vc), animated: true)
    }

    private func preflightIPA(_ ipa: URL) {
        let info: ForkASCIPAInfo
        do { info = try ForkASCPipeline.inspect(ipa) } catch {
            alert("Cannot read the .ipa", error.localizedDescription)
            return
        }
        showPreflight(title: "Preflight · \(info.name)", note: "\(info.bundleID) \(info.version) (\(info.build)). Nothing was uploaded.", findings: ForkPreflight.check(ipa: info))
        try? FileManager.default.removeItem(at: info.workFolder)
    }

    private func xcodeMenu(_ app: NXProject, at indexPath: IndexPath) {
        let name = app.projectConfig.displayName ?? (app.url as URL).lastPathComponent
        let sheet = UIAlertController(title: name, message: "Preflight first; Xcode on the Mac does the build.", preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Preflight", style: .default) { _ in self.preflightProject(app, then: nil) })
        sheet.addAction(UIAlertAction(title: "Preflight, then Xcode → App Store Connect", style: .default) { _ in self.preflightProject(app, then: .upload) })
        sheet.addAction(UIAlertAction(title: "Preflight, then Xcode Check (no upload)", style: .default) { _ in self.preflightProject(app, then: .check) })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = tableView
            pop.sourceRect = tableView.rectForRow(at: indexPath)
        }
        present(sheet, animated: true)
    }

    private func preflightProject(_ app: NXProject, then mode: ForkXcodeOnMac.Mode?, straightWhenClean: Bool = false) {
        let name = app.projectConfig.displayName ?? (app.url as URL).lastPathComponent
        /* 1.15.0: one upload per app at a time */
        let bundleID = app.projectConfig.bundleid ?? ""
        var token: UUID? = nil
        if mode == .upload && !bundleID.isEmpty {
            if uploadRunning(bundleID) {
                askAboutRunningUpload(app, then: .upload, straightWhenClean: straightWhenClean)
                return
            }
            let t = UUID()
            Self.inFlight[bundleID] = t
            token = t
        }
        let held: UUID? = token
        /* frees the app when this check ends (sendToXcode takes it over when it sends) */
        let release: () -> Void = {
            if let held, Self.inFlight[bundleID] == held { Self.inFlight[bundleID] = nil }
            if let held, Self.stage?.token == held { Self.stage = nil }
        }
        /* 1.16.0: still this upload? (Cancel, or Cancel It and Start Again, replaced it) */
        let current: () -> Bool = { held == nil || Self.inFlight[bundleID] == held }
        let say: (String, [String]?) -> Void = { text, messages in
            if let held { Self.stage = (bundleID, held, name, text) }
            self.setStatus(text, messages: messages, follow: straightWhenClean)
        }
        say("Preflight of \(name): fixing version / build, compiling it in Nyxian, then checking…", [])
        Task { @MainActor in
            /* 1.13.0: an upload first moves the version / build past what Apple and earlier uploads used */
            var numberNotes: [String] = []
            if mode == .upload {
                numberNotes = await ForkBuildNumbers.prepare(app)
                guard current() else { return }
                say("Preflight of \(name): compiling it in Nyxian, then checking…", numberNotes)
            }
            let findings = await ForkPreflight.check(project: app, forXcode: true)
            guard current() else { return }
            let errors = findings.filter { $0.level == .error }.count
            self.setStatus("Preflight of \(name): \(errors) error(s).", messages: numberNotes, follow: straightWhenClean)
            /* 1.14.0: Subir a Connect goes straight on (Preflight → Xcode → App Store Connect); what Preflight
               found is listed in Last Upload. Only an app that does not compile stops here: the Mac would fail too. */
            let noCompile = findings.contains { $0.level == .error && $0.title.hasSuffix("does not compile in Nyxian") }
            if straightWhenClean, !noCompile, let mode {
                let found = findings.filter { $0.level == .error || $0.level == .warning }.map {
                    ($0.level == .error ? "⚠️ " : "• ") + ($0.code.map { "\($0) · " } ?? "") + $0.title
                }
                release()
                self.sendToXcode(app, mode: mode, notes: numberNotes + (found.isEmpty ? ["✓ Preflight: no errors."] : ["Preflight found (sent anyway):"] + found))
                return
            }
            release()
            var action: (title: String, run: () -> Void)?
            if let mode {
                action = (mode == .upload ? "Xcode → App Store Connect" : "Xcode Check (no upload)", {
                    /* 1.15.0: the button of the Preflight window, too */
                    if mode == .upload && self.uploadRunning(bundleID) {
                        self.askAboutRunningUpload(app, then: .upload, straightWhenClean: false)
                        return
                    }
                    self.sendToXcode(app, mode: mode, notes: numberNotes)
                })
            }
            self.showPreflight(title: "Preflight · \(name)",
                               note: "The app and the widgets its Export embeds, as Xcode on the Mac will get them. Tap a finding with ⓘ to fix it in the project.",
                               findings: findings,
                               recheck: { await ForkPreflight.check(project: NXProject(url: app.url) ?? app, forXcode: true) },
                               action: action)
        }
    }

    /* 1.13.0: one automatic new try per app when Apple refuses the numbers */
    private var retryNumbers: Set<String> = []

    /* 1.15.0: apps being checked or sent right now (shared by every App Store Connect window) */
    nonisolated(unsafe) private static var inFlight: [String: UUID] = [:]

    /// 1.15.0: an upload of this app already running here, or sent and not answered yet (75 min)
    private func uploadRunning(_ bundleID: String) -> Bool {
        if bundleID.isEmpty { return false }
        if Self.inFlight[bundleID] != nil { return true }
        if let job = ForkXcodeOnMac.pending(for: bundleID), job.mode == ForkXcodeOnMac.Mode.upload.rawValue,
           Date().timeIntervalSince(job.started) < 75 * 60 { return true }
        return false
    }

    /// 1.15.0: instead of a second run: follow the first one, or cancel it and send again
    private func askAboutRunningUpload(_ app: NXProject, then mode: ForkXcodeOnMac.Mode, straightWhenClean: Bool) {
        let name = app.projectConfig.displayName ?? (app.url as URL).lastPathComponent
        let bundleID = app.projectConfig.bundleid ?? ""
        let job: ForkXcodeOnMac.Pending? = ForkXcodeOnMac.pending(for: bundleID)
        var since = ""
        if let job {
            let f = DateFormatter()
            f.dateFormat = "HH:mm"
            since = " (sent at \(f.string(from: job.started)), \(job.version) build \(job.build))"
        }
        let a = UIAlertController(title: "\(name) is already being uploaded",
                                  message: "An upload of this app is running\(since). Sending again would start a second run on GitHub.",
                                  preferredStyle: .alert)
        if let job {
            a.addAction(UIAlertAction(title: "Show Its Progress", style: .default) { _ in
                self.pinnedToBottom = true
                self.resumeXcode(job)
            })
            a.addAction(UIAlertAction(title: "Cancel Current Job and Start a New One", style: .destructive) { _ in
                self.pollTask?.cancel()
                self.setStatus("\(job.name): cancelling the running upload…", messages: [], follow: true)
                Task { @MainActor in
                    let said = await ForkXcodeOnMac.cancel(job)
                    Self.inFlight[bundleID] = nil
                    self.busy = false
                    self.setStatus("\(job.name): cancelled. \(said) Sending again…", messages: [], follow: true)
                    self.preflightProject(app, then: mode, straightWhenClean: straightWhenClean)
                }
            })
        }
        /* 1.16.0: still in Preflight here (nothing on GitHub yet): see it, or stop it and start again */
        if job == nil {
            a.message = "It is still in Preflight here (nothing sent to GitHub yet)\(Self.preflighting.map { ": " + $0.stage } ?? "")."
            a.addAction(UIAlertAction(title: "Show Its Progress", style: .default) { _ in
                self.pinnedToBottom = true
                if let p = Self.preflighting { self.setStatus("\(p.stage) (working…)", follow: true) }
            })
            a.addAction(UIAlertAction(title: "Cancel Current Job and Start a New One", style: .destructive) { _ in
                Self.inFlight[bundleID] = nil
                Self.stage = nil
                self.busy = false
                self.pinnedToBottom = true
                self.preflightProject(app, then: mode, straightWhenClean: straightWhenClean)
            })
        }
        a.addAction(UIAlertAction(title: "Close", style: .cancel))
        present(a, animated: true)
    }

    private func sendToXcode(_ app: NXProject, mode: ForkXcodeOnMac.Mode, notes: [String] = [], autoRetry: Bool = true) {
        let fresh = NXProject(url: app.url) ?? app
        let name = fresh.projectConfig.displayName ?? (fresh.url as URL).lastPathComponent
        let (version, build) = ForkPreflight.versions(fresh)
        if autoRetry { retryNumbers.insert(fresh.projectConfig.bundleid ?? "") } else { retryNumbers.remove(fresh.projectConfig.bundleid ?? "") }
        /* 1.15.0: this app counts as being sent until its answer is read */
        let sending = fresh.projectConfig.bundleid ?? ""
        let token = UUID()
        if mode == .upload && !sending.isEmpty { Self.inFlight[sending] = token }
        myBundleID = sending.isEmpty ? nil : sending
        let release: () -> Void = { if Self.inFlight[sending] == token { Self.inFlight[sending] = nil } }
        busy = true
        pollTask?.cancel()
        setStatus("\(name) \(version) (\(build)): starting…", messages: notes, follow: true)
        pollTask = Task { @MainActor in
            do {
                let result = try await ForkXcodeOnMac.send(fresh, mode: mode) { text in
                    Task { @MainActor in self.setStatus("\(name): \(text)", follow: true) }
                }
                release()
                await self.finishXcode(result, name: name, version: version, build: build,
                                       bundleID: fresh.projectConfig.bundleid ?? "", mode: mode)
            } catch {
                release()
                self.busy = false
                self.setStatus("\(name): \(error.localizedDescription)", messages: [])
                self.saveXcodeStatus(bundleID: fresh.projectConfig.bundleid ?? "", version: version, build: build, mode: mode, waitingForApple: false)
            }
        }
    }

    /// 1.6.0: an upload sent before Nyxian was closed or updated: follow it again (Refresh State, or on opening)
    private func resumeXcode(_ job: ForkXcodeOnMac.Pending) {
        let mode = ForkXcodeOnMac.Mode(rawValue: job.mode) ?? .upload
        myBundleID = job.bundleID.isEmpty ? nil : job.bundleID
        busy = true
        pollTask?.cancel()
        setStatus("\(job.name): looking for Xcode's progress…", messages: [], follow: true)
        pollTask = Task { @MainActor in
            do {
                let result = try await ForkXcodeOnMac.wait(for: job) { text in
                    Task { @MainActor in self.setStatus("\(job.name): \(text)", follow: true) }
                }
                await self.finishXcode(result, name: job.name, version: job.version, build: job.build, bundleID: job.bundleID, mode: mode)
            } catch {
                self.busy = false
                self.setStatus("\(job.name): \(error.localizedDescription)", messages: [])
                self.saveXcodeStatus(bundleID: job.bundleID, version: job.version, build: job.build, mode: mode, waitingForApple: false)
            }
        }
    }

    /// 1.7.0: cancel an upload still waiting for a Mac (or too slow on GitHub's)
    private func confirmCancel(_ job: ForkXcodeOnMac.Pending) {
        let a = UIAlertController(title: "Cancel this upload?",
                                  message: "\(job.name) \(job.version) (\(job.build)) stops on GitHub. Turn on your Mac (or wait) and send it again.",
                                  preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Keep Waiting", style: .cancel))
        a.addAction(UIAlertAction(title: "Cancel Upload", style: .destructive) { _ in
            /* 1.19.0: an upload of another app (Uploads in Progress): only that one stops */
            if let mine = self.myBundleID, job.bundleID != mine {
                Task { @MainActor in _ = await ForkXcodeOnMac.cancel(job) }
                return
            }
            self.pollTask?.cancel()
            self.setStatus("\(job.name): cancelling…", messages: [], follow: true)
            Task { @MainActor in
                let said = await ForkXcodeOnMac.cancel(job)
                self.busy = false
                self.setStatus("\(job.name) \(job.version) (\(job.build)): cancelled. \(said)", messages: [], follow: true)
                self.saveXcodeStatus(bundleID: job.bundleID, version: job.version, build: job.build,
                                     mode: ForkXcodeOnMac.Mode(rawValue: job.mode) ?? .upload, waitingForApple: false)
            }
        })
        present(a, animated: true)
    }

    /// 1.6.0: what Last upload showed, kept for the next time the screen opens
    private struct XcodeStatus: Codable {
        let text: String
        let messages: [String]
        let bundleID: String
        let version: String
        let build: String
        let mode: String
        /* uploaded, Apple still processing it: Refresh State asks Apple again */
        let waitingForApple: Bool
    }
    private static let xcodeStatusKey = "fork.xcode.lastStatus"

    private func saveXcodeStatus(bundleID: String, version: String, build: String, mode: ForkXcodeOnMac.Mode, waitingForApple: Bool) {
        let saved = XcodeStatus(text: status, messages: statusMessages, bundleID: bundleID, version: version, build: build,
                                mode: mode.rawValue, waitingForApple: waitingForApple)
        if let data = try? JSONEncoder().encode(saved) { UserDefaults.standard.set(data, forKey: Self.xcodeStatusKey) }
    }

    private var savedXcodeStatus: XcodeStatus? {
        guard let data = UserDefaults.standard.data(forKey: Self.xcodeStatusKey) else { return nil }
        return try? JSONDecoder().decode(XcodeStatus.self, from: data)
    }

    /// 1.6.0: on opening the screen: an upload still on its way is followed again; else how the last one ended
    private func restoreXcodeStatus() {
        /* 1.19.0: the newest upload nobody follows is this window's; the others are followed in the background */
        if let job = ForkXcodeOnMac.pendings.last(where: { !ForkXcodeOnMac.isFollowed($0.request) }) {
            let f = DateFormatter()
            f.dateStyle = .none
            f.timeStyle = .short
            status = "\(job.name) \(job.version) (\(job.build)): sent to Xcode at \(f.string(from: job.started)). Looking for its progress…"
            resumeXcode(job)
        } else if let saved = savedXcodeStatus, lastUploadID == nil || status.isEmpty {
            status = saved.text
            statusMessages = saved.messages
        }
    }

    /// 1.6.0: uploaded, Apple was still processing it: ask again
    private func refreshApple(_ saved: XcodeStatus) {
        pollTask?.cancel()
        /* the app's name: what comes before " <version> (<build)" or before ":" */
        let marker = " \(saved.version) (\(saved.build))"
        let name = saved.text.range(of: marker).map { String(saved.text[..<$0.lowerBound]) }
            ?? saved.text.components(separatedBy: ":").first ?? "App"
        pollTask = Task { @MainActor in
            guard let state = try? await ForkXcodeOnMac.processingState(bundleID: saved.bundleID, version: saved.version, build: saved.build) else {
                self.setStatus(saved.text + "\n(Apple's state could not be read now.)", messages: saved.messages, follow: true)
                return
            }
            let mode = ForkXcodeOnMac.Mode(rawValue: saved.mode) ?? .upload
            switch state {
            case "VALID":
                self.setStatus("\(name) \(saved.version) (\(saved.build)): ✅ ready in App Store Connect and TestFlight.", messages: saved.messages, follow: true)
                self.saveXcodeStatus(bundleID: saved.bundleID, version: saved.version, build: saved.build, mode: mode, waitingForApple: false)
            case "INVALID", "FAILED":
                self.setStatus("\(name) \(saved.version) (\(saved.build)): ❌ Apple marked the build \(state). Its e-mail says why.", messages: saved.messages, follow: true)
                self.saveXcodeStatus(bundleID: saved.bundleID, version: saved.version, build: saved.build, mode: mode, waitingForApple: false)
            default:
                self.setStatus("\(name) \(saved.version) (\(saved.build)): Apple's state \(state)…", messages: saved.messages, follow: true)
                self.saveXcodeStatus(bundleID: saved.bundleID, version: saved.version, build: saved.build, mode: mode, waitingForApple: true)
            }
        }
    }

    /// How Xcode's answer is shown; after an upload, Apple's processing is followed
    private func finishXcode(_ result: ForkXcodeOnMac.Result, name: String, version: String, build: String, bundleID: String, mode: ForkXcodeOnMac.Mode) async {
        self.busy = false
        var messages: [String] = []
        if !result.xcode.isEmpty { messages.append(result.xcode) }
        /* 1.4.0: how it went, in Xcode's own words when the log has them */
        let where_ = result.log.map { "Files › On My iPad › Nyxian › AppStoreConnect › \($0.lastPathComponent)" } ?? "the App Store (Xcode) workflow on GitHub"
        if result.ok {
            messages += result.summary.isEmpty ? (mode == .check ? ["✅ ** ARCHIVE SUCCEEDED **"] : ["✅ ** ARCHIVE SUCCEEDED **", "✅ Upload succeeded"]) : result.summary.map { "✅ " + $0 }
        } else {
            let failed = result.summary.filter { $0.contains("FAILED") || $0.localizedCaseInsensitiveContains("failed") }
            let stage = ["project": "making the Xcode project", "archive": "the archive (build)", "upload": "signing and uploading", "start": "getting the projects"][result.stage] ?? result.stage
            messages.append(failed.isEmpty ? "❌ Error in \(stage)" : failed.map { "❌ " + $0 }.joined(separator: "\n"))
            messages.append("See the log: \(where_)")
        }
        messages += result.issues
        if result.ok && result.log != nil { messages.append("Full Xcode log: \(where_)") }
        func keep(_ waiting: Bool) { self.saveXcodeStatus(bundleID: bundleID, version: version, build: build, mode: mode, waitingForApple: waiting) }
        guard result.ok else {
            /* 1.13.0: Apple refused the numbers (build already used / version closed): remember, fix, try once more */
            if mode == .upload {
                let logText = (result.log.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "") + "\n" + (result.issues + result.summary).joined(separator: "\n")
                let problem = ForkBuildNumbers.problem(in: logText)
                ForkBuildNumbers.record(bundleID: bundleID, version: version, build: build, problem: problem ?? "error")
                if let problem, retryNumbers.remove(bundleID) != nil,
                   let app = ForkXcodeOnMac.apps().first(where: { $0.projectConfig.bundleid == bundleID }) {
                    let fixed = await ForkBuildNumbers.prepare(app)
                    let (v2, b2) = ForkPreflight.versions(NXProject(url: app.url) ?? app)
                    if v2 != version || b2 != build {
                        let why = problem == "build" ? "Apple already had build \(build) of \(version)" : "Apple closed version \(version)"
                        self.sendToXcode(app, mode: .upload, notes: ["↻ \(why): trying again as \(v2) (\(b2))."] + fixed, autoRetry: false)
                        return
                    }
                }
            }
            self.setStatus("\(name): ❌ Xcode stopped in \(["project": "the Xcode project", "archive": "the build", "upload": "signing / upload", "start": "the start"][result.stage] ?? result.stage).", messages: messages, follow: true)
            keep(false)
            return
        }
        /* 1.13.0: remembered, so the next upload starts past it */
        if mode == .upload { ForkBuildNumbers.record(bundleID: bundleID, version: version, build: build, problem: nil) }
        if mode == .check {
            self.setStatus("\(name): ✅ Xcode built the archive (not signed, not uploaded).", messages: messages, follow: true)
            keep(false)
            return
        }
        self.setStatus("\(name) \(version) (\(build)): ✅ uploaded by Xcode. Apple is processing it…", messages: messages, follow: true)
        keep(true)
        /* 1.5.0: TestFlight group "Yo" with automatic distribution, you in it */
        messages += await ForkTestFlight.ensureInternalGroup(bundleID: bundleID)
        self.setStatus("\(name) \(version) (\(build)): ✅ uploaded by Xcode. Apple is processing it…", messages: messages, follow: true)
        keep(true)
        let deadline = Date().addingTimeInterval(45 * 60)
        while !Task.isCancelled && Date() < deadline {
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let state = try? await ForkXcodeOnMac.processingState(bundleID: bundleID, version: version, build: build) else { continue }
            switch state {
            case "VALID":
                /* 1.5.1: Apple refuses testers while no build is ready; try again now */
                if messages.contains(where: { $0.hasPrefix("TestFlight:") && ($0.contains("409") || $0.contains("cannot be assigned") || $0.contains("once the build is ready")) }) {
                    messages += await ForkTestFlight.ensureInternalGroup(bundleID: bundleID)
                }
                self.setStatus("\(name) \(version) (\(build)): ✅ ready in App Store Connect and TestFlight.", messages: messages, follow: true)
                keep(false)
                return
            case "INVALID", "FAILED":
                self.setStatus("\(name) \(version) (\(build)): ❌ Apple marked the build \(state). Its e-mail says why.", messages: messages, follow: true)
                keep(false)
                return
            default:
                self.setStatus("\(name) \(version) (\(build)): Apple's state \(state)…", messages: messages)
                keep(true)
            }
        }
    }

    /// Reads the upload's state (every 20 s until COMPLETE or FAILED, for up to 30 min)
    private func follow(_ id: String, once: Bool, extra: [String] = []) {
        pollTask?.cancel()
        pollTask = Task { @MainActor in
            let deadline = Date().addingTimeInterval(30 * 60)
            repeat {
                do {
                    let s = try await ForkASCPipeline.state(of: id)
                    let text: String
                    switch s.state {
                    case "COMPLETE": text = "Done: the build is in App Store Connect (TestFlight shows it once processed)."
                    case "FAILED": text = "Apple did not accept the build:"
                    default: text = "Apple's state: \(s.state)"
                    }
                    setStatus(text, messages: s.messages + extra)
                    if s.finished || once { return }
                } catch {
                    setStatus("Could not read the state: \(error.localizedDescription)")
                    if once { return }
                }
                try? await Task.sleep(nanoseconds: 20_000_000_000)
            } while !Task.isCancelled && Date() < deadline
        }
    }
}

// MARK: - 1.9.0: TestFlight Testers (your apps, their groups, who is in each)

/// Settings › App Store Connect › TestFlight (top right): add and remove testers
/// from your TestFlight groups with the API key, without App Store Connect's web.
final class ForkTestFlightAppsViewController: UITableViewController {
    private var apps: [ForkASCAPI.App] = []
    private var status = "Loading your apps…"
    private var working = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "TestFlight Testers"
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .refresh, target: self, action: #selector(load))
        load()
    }

    @objc private func load() {
        guard ForkASCAccount.isConfigured else {
            status = "Add the App Store Connect API key first (API Key section)."
            tableView.reloadData()
            return
        }
        Task { @MainActor in
            do {
                self.apps = try await ForkASCAPI.apps().sorted { $0.name.lowercased() < $1.name.lowercased() }
                self.status = "\(self.apps.count) app(s) in App Store Connect."
            } catch {
                self.status = error.localizedDescription
            }
            self.tableView.reloadData()
        }
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Testers of all my apps" : "My apps"
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        if section == 0 {
            return "Each person here is put in the internal group \"\(ForkTestFlight.groupName)\" (automatic distribution) of every app now, and of each app Xcode on Mac uploads later, so new apps and builds reach them by themselves. An internal group only takes users of your App Store Connect team who accepted their invitation (Users and Access, with access to all apps). Swipe to take someone out."
        }
        return status
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? ForkTestFlight.everyone.count + 1 : apps.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if indexPath.section == 0 {
            let everyone = ForkTestFlight.everyone
            if indexPath.row < everyone.count {
                c.textLabel?.text = everyone[indexPath.row]
                c.imageView?.image = UIImage(systemName: "person.fill")
                c.selectionStyle = .none
            } else {
                c.textLabel?.text = working ? "Working…" : "Add a Person to All My Apps…"
                c.textLabel?.textColor = working ? .secondaryLabel : .systemBlue
                c.imageView?.image = UIImage(systemName: "person.badge.plus")
            }
            return c
        }
        let app = apps[indexPath.row]
        c.textLabel?.text = app.name
        c.detailTextLabel?.text = app.bundleID
        c.detailTextLabel?.textColor = .secondaryLabel
        c.accessoryType = .disclosureIndicator
        return c
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        indexPath.section == 0 && indexPath.row < ForkTestFlight.everyone.count && !working
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, indexPath.section == 0 else { return }
        let email = ForkTestFlight.everyone[indexPath.row]
        ForkTestFlight.everyone.removeAll { $0 == email }
        tableView.reloadData()
        let ask = UIAlertController(title: email, message: "No longer added to new apps. Take them out of the group \"\(ForkTestFlight.groupName)\" of all your apps too?", preferredStyle: .alert)
        ask.addAction(UIAlertAction(title: "Keep Them in the Groups", style: .cancel))
        ask.addAction(UIAlertAction(title: "Take Them Out", style: .destructive) { _ in self.everywhere(email, add: false) })
        present(ask, animated: true)
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1 {
            navigationController?.pushViewController(ForkTestFlightGroupsViewController(app: apps[indexPath.row]), animated: true)
            return
        }
        guard indexPath.row == ForkTestFlight.everyone.count, !working else { return }
        Task { @MainActor in
            let users = (try? await ForkTestFlight.teamUsers()) ?? []
            let sheet = UIAlertController(title: "Add to All My Apps", message: "Users of your App Store Connect team:", preferredStyle: .actionSheet)
            for u in users where !ForkTestFlight.everyone.contains(where: { $0.caseInsensitiveCompare(u.email) == .orderedSame }) {
                sheet.addAction(UIAlertAction(title: u.name.isEmpty ? u.email : "\(u.name) · \(u.email)", style: .default) { _ in self.everywhere(u.email, add: true) })
            }
            sheet.addAction(UIAlertAction(title: "Other E-mail…", style: .default) { _ in
                ForkTestFlightUI.askEmail(from: self, title: "Add to All My Apps", names: false) { email, _, _ in self.everywhere(email, add: true) }
            })
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            if let pop = sheet.popoverPresentationController {
                pop.sourceView = self.tableView
                pop.sourceRect = self.tableView.rectForRow(at: indexPath)
            }
            self.present(sheet, animated: true)
        }
    }

    /// Adds (or takes out) one person in the group "Yo" of every app
    private func everywhere(_ email: String, add: Bool) {
        if add && !ForkTestFlight.everyone.contains(where: { $0.caseInsensitiveCompare(email) == .orderedSame }) {
            ForkTestFlight.everyone.append(email)
        }
        working = true
        tableView.reloadData()
        Task { @MainActor in
            var done = 0
            var problems: [String] = []
            for (i, app) in self.apps.enumerated() {
                self.status = "\(add ? "Adding" : "Taking out") \(email): \(app.name) (\(i + 1)/\(self.apps.count))…"
                self.tableView.reloadData()
                do {
                    if add {
                        let group = try await ForkTestFlight.internalGroup(app: app.id)
                        let inside = try await ForkTestFlight.testers(group: group)
                        if !inside.contains(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) {
                            try await ForkTestFlight.add(email: email, toGroup: group)
                        }
                    } else if let group = try await ForkTestFlight.groups(app: app.id).first(where: { $0.isInternal && $0.name == ForkTestFlight.groupName }),
                              let tester = try await ForkTestFlight.testers(group: group.id).first(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) {
                        try await ForkTestFlight.remove(tester: tester.id, fromGroup: group.id)
                    }
                    done += 1
                } catch {
                    problems.append("\(app.name): \(error.localizedDescription)")
                }
            }
            self.working = false
            self.status = "\(self.apps.count) app(s) in App Store Connect."
            self.tableView.reloadData()
            let text = "\(add ? "Added to" : "Taken out of") \"\(ForkTestFlight.groupName)\" in \(done) of \(self.apps.count) app(s)."
                + (problems.isEmpty ? (add ? " Each app sends its invitation e-mail once." : "") : "\n\n" + problems.prefix(6).joined(separator: "\n"))
            ForkTestFlightUI.alert(from: self, email, text)
        }
    }
}

/// The TestFlight groups of one app
final class ForkTestFlightGroupsViewController: UITableViewController {
    private let app: ForkASCAPI.App
    private var groups: [ForkTestFlight.Group] = []
    private var status = "Loading…"

    init(app: ForkASCAPI.App) {
        self.app = app
        super.init(style: .insetGrouped)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = app.name
        load()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !groups.isEmpty { load() }
    }

    private func load() {
        Task { @MainActor in
            do {
                self.groups = try await ForkTestFlight.groups(app: self.app.id)
                self.status = self.groups.isEmpty ? "No TestFlight groups yet: Xcode on Mac makes \"\(ForkTestFlight.groupName)\" after the first upload." : ""
            } catch {
                self.status = error.localizedDescription
            }
            self.tableView.reloadData()
        }
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        status.isEmpty ? "Internal: users of your team (up to 100). External: anyone with an e-mail (Apple reviews the first build of each version)." : status
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { groups.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let g = groups[indexPath.row]
        let c = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        c.textLabel?.text = g.name
        c.detailTextLabel?.text = (g.isInternal ? "Internal" : "External") + (g.publicLink != nil ? " · public link" : "")
        c.detailTextLabel?.textColor = .secondaryLabel
        c.imageView?.image = UIImage(systemName: g.isInternal ? "person.2.fill" : "globe")
        c.accessoryType = .disclosureIndicator
        return c
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        navigationController?.pushViewController(ForkTestFlightTestersViewController(app: app, group: groups[indexPath.row]), animated: true)
    }
}

/// Who is in one TestFlight group: + adds, swipe takes out
final class ForkTestFlightTestersViewController: UITableViewController {
    private let app: ForkASCAPI.App
    private let group: ForkTestFlight.Group
    private var testers: [ForkTestFlight.Tester] = []
    private var status = "Loading…"

    init(app: ForkASCAPI.App, group: ForkTestFlight.Group) {
        self.app = app
        self.group = group
        super.init(style: .insetGrouped)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = group.name
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addTapped(_:)))
        load()
    }

    private func load() {
        Task { @MainActor in
            do {
                self.testers = try await ForkTestFlight.testers(group: self.group.id)
                self.status = "\(self.testers.count) tester(s) in \(self.group.name) (\(self.group.isInternal ? "internal" : "external")) of \(self.app.name). Swipe a person to take them out."
            } catch {
                self.status = error.localizedDescription
            }
            self.tableView.reloadData()
        }
    }

    override func numberOfSections(in tableView: UITableView) -> Int { group.publicLink == nil ? 1 : 2 }

    private func isLink(_ section: Int) -> Bool { group.publicLink != nil && section == 0 }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        isLink(section) ? "Public link (tap to copy)" : "Testers"
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        isLink(section) ? nil : status
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        isLink(section) ? 1 : testers.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if isLink(indexPath.section) {
            c.textLabel?.text = group.publicLink
            c.textLabel?.textColor = .systemBlue
            c.imageView?.image = UIImage(systemName: "link")
            return c
        }
        let t = testers[indexPath.row]
        c.textLabel?.text = t.email
        c.detailTextLabel?.text = t.name.isEmpty ? nil : t.name
        c.detailTextLabel?.textColor = .secondaryLabel
        c.imageView?.image = UIImage(systemName: "person.fill")
        c.selectionStyle = .none
        return c
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if isLink(indexPath.section), let link = group.publicLink {
            UIPasteboard.general.string = link
            ForkTestFlightUI.alert(from: self, "Public link copied", link)
        }
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { !isLink(indexPath.section) }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, !isLink(indexPath.section) else { return }
        let t = testers[indexPath.row]
        Task { @MainActor in
            do {
                try await ForkTestFlight.remove(tester: t.id, fromGroup: self.group.id)
                self.testers.removeAll { $0.id == t.id }
                self.status = "\(t.email) taken out of \(self.group.name)."
            } catch {
                ForkTestFlightUI.alert(from: self, "Could not take out \(t.email)", error.localizedDescription)
            }
            self.tableView.reloadData()
        }
    }

    @objc private func addTapped(_ sender: UIBarButtonItem) {
        guard group.isInternal else {
            ForkTestFlightUI.askEmail(from: self, title: "Add to \(group.name)", names: true) { email, first, last in self.add(email, first, last) }
            return
        }
        Task { @MainActor in
            let users: [ForkTestFlight.TeamUser]
            do { users = try await ForkTestFlight.teamUsers() } catch {
                ForkTestFlightUI.alert(from: self, "Could not read your team", error.localizedDescription)
                return
            }
            let free = users.filter { u in !self.testers.contains(where: { $0.email.caseInsensitiveCompare(u.email) == .orderedSame }) }
            let sheet = UIAlertController(title: "Add to \(self.group.name)",
                                          message: free.isEmpty ? "Everyone in your App Store Connect team is already here. An internal group only takes team users: invite more in App Store Connect › Users and Access." : "An internal group takes users of your App Store Connect team:",
                                          preferredStyle: .actionSheet)
            for u in free {
                sheet.addAction(UIAlertAction(title: u.name.isEmpty ? u.email : "\(u.name) · \(u.email)", style: .default) { _ in self.add(u.email, "", "") })
            }
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            sheet.popoverPresentationController?.barButtonItem = sender
            self.present(sheet, animated: true)
        }
    }

    private func add(_ email: String, _ first: String, _ last: String) {
        status = "Adding \(email)…"
        tableView.reloadData()
        Task { @MainActor in
            do {
                try await ForkTestFlight.add(email: email, first: first, last: last, toGroup: self.group.id)
                self.load()
                ForkTestFlightUI.alert(from: self, "Added", "\(email) is in \(self.group.name). Apple sends the invitation e-mail; once accepted, the builds of this group appear in their TestFlight app.")
            } catch {
                self.status = error.localizedDescription
                self.tableView.reloadData()
                ForkTestFlightUI.alert(from: self, "Could not add \(email)", error.localizedDescription)
            }
        }
    }
}

enum ForkTestFlightUI {
    static func alert(from vc: UIViewController, _ title: String, _ message: String) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        vc.present(a, animated: true)
    }

    static func askEmail(from vc: UIViewController, title: String, names: Bool, then: @escaping (String, String, String) -> Void) {
        let a = UIAlertController(title: title, message: names ? "Their e-mail (Apple sends the invitation there) and, if you like, their name." : "Their e-mail: the one of their App Store Connect user.", preferredStyle: .alert)
        a.addTextField { f in f.placeholder = "e-mail"; f.keyboardType = .emailAddress; f.autocapitalizationType = .none; f.autocorrectionType = .no }
        if names {
            a.addTextField { f in f.placeholder = "First name (optional)"; f.autocapitalizationType = .words }
            a.addTextField { f in f.placeholder = "Last name (optional)"; f.autocapitalizationType = .words }
        }
        a.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        a.addAction(UIAlertAction(title: "Add", style: .default) { _ in
            let email = (a.textFields?[0].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard email.contains("@"), email.contains(".") else {
                ForkTestFlightUI.alert(from: vc, "E-mail", "\"\(email)\" is not an e-mail address.")
                return
            }
            let first = names ? (a.textFields?[1].text ?? "").trimmingCharacters(in: .whitespaces) : ""
            let last = names ? (a.textFields?[2].text ?? "").trimmingCharacters(in: .whitespaces) : ""
            then(email, first, last)
        })
        vc.present(a, animated: true)
    }
}
