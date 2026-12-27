/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-27 16:37 America/Mazatlan): closer to Chromium/puppeteer: pages of one browser share cookies
    (cookies, setCookie, deleteCookie); events from the page (console, pageerror, dialog, load,
    framenavigated, popup, requestfailed) sent to the script by long polling; dialogs answered by the script
    (accept / dismiss, prompt text) or dismissed after 10 s; exposeFunction (the page calls back into Node);
    evaluateOnNewDocument; goBack, goForward, reload, waitForNavigation; extra HTTP headers (main
    navigation), HTTP authentication, JavaScript on/off; blocking requests by type and URL (WebKit content
    rules); screenshot clip (elements) and transparent background; PDF with printBackground, header and footer
    templates (pageNumber, totalPages, title, url, date) and pageRanges. Needs proper testing.
  - 1.0.0 (2026-12-27 16:17 America/Mazatlan): a browser for Node scripts without Chromium (puppeteer can not
    run on iOS): hidden WKWebViews driven over a small HTTP server on 127.0.0.1 with a random token, used by
    the bundled npm module "nyxian-browser" (puppeteer-like: launch, newPage, goto, setContent, evaluate,
    screenshot, pdf, setViewport, close). The server starts with Node's environment (ForkNode.environment) and
    passes NYXIAN_WEBRENDER (address) and NYXIAN_WEBRENDER_TOKEN. Needs proper testing.
*/

import Foundation
import UIKit
import WebKit
import Network

final class ForkWebRender: NSObject {
    static let shared = ForkWebRender()
    static let version = "1.1.0"

    private(set) var port: UInt16 = 0
    let token = UUID().uuidString.replacingOccurrences(of: "-", with: "")
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "fork.webrender.server")
    private let startLock = NSLock()

    /// Pages by id, and one cookie jar per browser (main thread only)
    private var pages: [String: ForkWebPage] = [:]
    private var stores: [String: WKWebsiteDataStore] = [:]
    private var janitor: Timer?

    /// Starts the server once; returns the variables for Node's environment (empty if it could not start)
    func environment() -> [String: String] {
        startLock.lock()
        defer { startLock.unlock() }
        if listener == nil { start() }
        guard port != 0 else { return [:] }
        return ["NYXIAN_WEBRENDER": "http://127.0.0.1:\(port)", "NYXIAN_WEBRENDER_TOKEN": token]
    }

    private func start() {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: .any)
        guard let listener = try? NWListener(using: parameters) else { return }
        let ready = DispatchSemaphore(value: 0)
        var assigned: UInt16 = 0
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready: assigned = listener.port?.rawValue ?? 0; ready.signal()
            case .failed: ready.signal()
            default: break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in self?.serve(connection) }
        listener.start(queue: queue)
        _ = ready.wait(timeout: .now() + 3)
        guard assigned != 0 else { listener.cancel(); return }
        self.listener = listener
        self.port = assigned
        DispatchQueue.main.async { self.startJanitor() }
    }

    // MARK: HTTP (one request per connection: POST /cmd, JSON in and out)

    private func serve(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(connection, buffer: Data())
    }

    private func receive(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, complete, error in
            guard let self else { connection.cancel(); return }
            var buffer = buffer
            if let data { buffer.append(data) }
            if let end = buffer.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: buffer[..<end.lowerBound], as: UTF8.self)
                var length = 0
                for line in head.components(separatedBy: "\r\n") {
                    let parts = line.split(separator: ":", maxSplits: 1)
                    if parts.count == 2, parts[0].lowercased() == "content-length" {
                        length = Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
                    }
                }
                let body = buffer[end.upperBound...]
                if body.count >= length {
                    self.handle(connection, head: head, body: Data(body.prefix(length)))
                    return
                }
                if length > 256 << 20 { self.reply(connection, status: "413 Payload Too Large", json: ["error": "request too large"]); return }
            } else if buffer.count > 65536 {
                connection.cancel(); return
            }
            if complete || error != nil { connection.cancel(); return }
            self.receive(connection, buffer: buffer)
        }
    }

    private func handle(_ connection: NWConnection, head: String, body: Data) {
        let first = head.components(separatedBy: "\r\n").first ?? ""
        guard first.hasPrefix("POST /cmd") else {
            reply(connection, status: "404 Not Found", json: ["error": "use POST /cmd"]); return
        }
        guard let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            reply(connection, status: "400 Bad Request", json: ["error": "the body is not JSON"]); return
        }
        guard (object["token"] as? String) == token else {
            reply(connection, status: "403 Forbidden", json: ["error": "wrong token"]); return
        }
        DispatchQueue.main.async {
            self.run(object) { result in
                switch result {
                case .success(let value): self.reply(connection, status: "200 OK", json: ["ok": true, "result": value ?? NSNull()])
                case .failure(let error): self.reply(connection, status: "500 Internal Server Error", json: ["ok": false, "error": error.localizedDescription])
                }
            }
        }
    }

    private func reply(_ connection: NWConnection, status: String, json: [String: Any]) {
        let data = (try? JSONSerialization.data(withJSONObject: json, options: [.fragmentsAllowed])) ?? Data("{\"ok\":false,\"error\":\"result is not JSON\"}".utf8)
        var response = Data("HTTP/1.1 \(status)\r\nContent-Type: application/json\r\nContent-Length: \(data.count)\r\nConnection: close\r\n\r\n".utf8)
        response.append(data)
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }

    // MARK: Commands (main thread)

    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private func store(for owner: String) -> WKWebsiteDataStore {
        if let store = stores[owner] { return store }
        let store = WKWebsiteDataStore.nonPersistent()
        stores[owner] = store
        return store
    }

    private func run(_ c: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) {
        let op = c["op"] as? String ?? ""
        let owner = c["browser"] as? String ?? ""
        switch op {
        case "ping":
            done(.success(["version": Self.version])); return
        case "newPage":
            guard let host = hostView() else { done(.failure(Failure(message: "Nyxian has no window to hold the page (is it in the background?)"))); return }
            let page = ForkWebPage(owner: owner, store: store(for: owner), host: host,
                                   width: c["width"] as? Double ?? 800, height: c["height"] as? Double ?? 600)
            pages[page.id] = page
            done(.success(["page": page.id])); return
        case "closeBrowser":
            for (id, page) in pages where page.owner == owner { page.close(); pages[id] = nil }
            stores[owner] = nil
            done(.success(nil)); return
        case "cookies", "setCookie", "deleteCookie":
            ForkWebCookies.run(op, c, store: store(for: owner), done: done); return
        default:
            break
        }
        guard let id = c["page"] as? String, let page = pages[id] else {
            done(.failure(Failure(message: "that page is closed"))); return
        }
        page.lastUse = Date()
        switch op {
        case "close":
            page.close(); pages[id] = nil; done(.success(nil))
        case "goto":
            page.goto(c["url"] as? String ?? "", timeout: c["timeout"] as? Double ?? 30, done: done)
        case "setContent":
            page.setContent(c["html"] as? String ?? "", folder: c["cwd"] as? String, timeout: c["timeout"] as? Double ?? 30, done: done)
        case "goBack", "goForward", "reload":
            page.history(op, timeout: c["timeout"] as? Double ?? 30, done: done)
        case "waitForNavigation":
            page.waitForNavigation(timeout: c["timeout"] as? Double ?? 30, done: done)
        case "evaluate":
            page.evaluate(c["body"] as? String ?? "return null", arguments: c["args"] as? [Any] ?? [], done: done)
        case "evaluateOnNewDocument":
            page.addDocumentScript(c["source"] as? String ?? "")
            done(.success(nil))
        case "expose":
            page.expose(c["name"] as? String ?? "")
            done(.success(nil))
        case "resolveCall":
            page.resolveCall(c["callId"] as? Int ?? 0, ok: c["ok"] as? Bool ?? false, value: c["value"])
            done(.success(nil))
        case "events":
            page.events(wait: c["wait"] as? Double ?? 15, done: done)
        case "dialogMode":
            page.handlesDialogs = c["handled"] as? Bool ?? false
            done(.success(nil))
        case "dialog":
            page.answerDialog(c["id"] as? Int ?? 0, accept: c["accept"] as? Bool ?? false, text: c["text"] as? String)
            done(.success(nil))
        case "setViewport":
            page.resize(width: c["width"] as? Double ?? 800, height: c["height"] as? Double ?? 600)
            done(.success(nil))
        case "setUserAgent":
            page.webView.customUserAgent = c["userAgent"] as? String
            done(.success(nil))
        case "setExtraHTTPHeaders":
            page.extraHeaders = c["headers"] as? [String: String] ?? [:]
            done(.success(nil))
        case "authenticate":
            if let user = c["username"] as? String {
                page.credential = URLCredential(user: user, password: c["password"] as? String ?? "", persistence: .forSession)
            } else {
                page.credential = nil
            }
            done(.success(nil))
        case "setJavaScriptEnabled":
            page.webView.configuration.defaultWebpagePreferences.allowsContentJavaScript = c["enabled"] as? Bool ?? true
            done(.success(nil))
        case "blockRequests":
            page.blockRequests(types: c["resourceTypes"] as? [String] ?? [], patterns: c["urlPatterns"] as? [String] ?? [], done: done)
        case "screenshot":
            page.screenshot(c, done: done)
        case "pdf":
            page.pdf(c, done: done)
        default:
            done(.failure(Failure(message: "unknown command \(op)")))
        }
    }

    /// The npm module "nyxian-browser" (tools/fork/node-browser/index.js), written next to the npm packages that
    /// come with Nyxian so require() and import() both find it
    func installModule(in modules: URL) {
        let folder = modules.appendingPathComponent("nyxian-browser")
        let index = folder.appendingPathComponent("index.js")
        if let current = try? String(contentsOf: index, encoding: .utf8), current == Self.moduleSource { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let package = #"{"name":"nyxian-browser","version":"1.1.0","main":"index.js","license":"MIT"}"#
        try? Data(package.utf8).write(to: folder.appendingPathComponent("package.json"))
        try? Data(Self.moduleSource.utf8).write(to: index)
    }

    /// An invisible view in Nyxian's window: WebKit only draws views that are in a window
    private var holder: UIView?
    private func hostView() -> UIView? {
        if let holder, holder.window != nil { return holder }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        guard let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first else { return nil }
        // as big as the window and behind everything: WebKit treats the pages as on screen, the user sees nothing
        let view = UIView(frame: window.bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.isUserInteractionEnabled = false
        view.alpha = 0.011
        view.accessibilityElementsHidden = true
        window.addSubview(view)
        window.sendSubviewToBack(view)
        holder = view
        return view
    }

    private func startJanitor() {
        janitor?.invalidate()
        janitor = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            let limit = Date().addingTimeInterval(-600)
            for (id, page) in self.pages where page.lastUse < limit { page.close(); self.pages[id] = nil }
        }
    }
}

/// Cookies of one browser (its pages share them, like a Chromium browser context)
enum ForkWebCookies {
    static func run(_ op: String, _ c: [String: Any], store: WKWebsiteDataStore, done: @escaping (Result<Any?, Error>) -> Void) {
        let jar = store.httpCookieStore
        switch op {
        case "cookies":
            let hosts = (c["urls"] as? [String] ?? []).compactMap { URL(string: $0)?.host?.lowercased() }
            jar.getAllCookies { cookies in
                let chosen = cookies.filter { cookie in
                    guard !hosts.isEmpty else { return true }
                    let domain = cookie.domain.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
                    return hosts.contains { $0 == domain || $0.hasSuffix("." + domain) }
                }
                done(.success(chosen.map(describe)))
            }
        case "setCookie":
            let list = c["cookies"] as? [[String: Any]] ?? []
            let group = DispatchGroup()
            var added = 0
            for item in list {
                guard let cookie = make(item) else { continue }
                group.enter()
                added += 1
                jar.setCookie(cookie) { group.leave() }
            }
            group.notify(queue: .main) { done(.success(["set": added])) }
        default:
            let list = c["cookies"] as? [[String: Any]] ?? []
            jar.getAllCookies { cookies in
                let group = DispatchGroup()
                for item in list {
                    let name = item["name"] as? String ?? ""
                    let host = (item["url"] as? String).flatMap { URL(string: $0)?.host } ?? (item["domain"] as? String)
                    for cookie in cookies where cookie.name == name {
                        if let host, !host.isEmpty {
                            let domain = cookie.domain.trimmingCharacters(in: CharacterSet(charactersIn: "."))
                            guard host == domain || host.hasSuffix("." + domain) || domain.hasSuffix(host) else { continue }
                        }
                        group.enter()
                        jar.delete(cookie) { group.leave() }
                    }
                }
                group.notify(queue: .main) { done(.success(nil)) }
            }
        }
    }

    private static func describe(_ cookie: HTTPCookie) -> [String: Any] {
        var out: [String: Any] = [
            "name": cookie.name, "value": cookie.value, "domain": cookie.domain, "path": cookie.path,
            "expires": cookie.expiresDate.map { $0.timeIntervalSince1970 } ?? -1,
            "httpOnly": cookie.isHTTPOnly, "secure": cookie.isSecure, "session": cookie.isSessionOnly,
        ]
        if let policy = cookie.sameSitePolicy { out["sameSite"] = policy.rawValue.capitalized }
        return out
    }

    private static func make(_ item: [String: Any]) -> HTTPCookie? {
        guard let name = item["name"] as? String, let value = item["value"] as? String else { return nil }
        var properties: [HTTPCookiePropertyKey: Any] = [.name: name, .value: value, .path: item["path"] as? String ?? "/"]
        if let url = (item["url"] as? String).flatMap(URL.init(string:)) {
            properties[.originURL] = url
            properties[.domain] = item["domain"] as? String ?? url.host ?? ""
        } else if let domain = item["domain"] as? String {
            properties[.domain] = domain
        } else {
            return nil
        }
        if let expires = item["expires"] as? Double, expires > 0 { properties[.expires] = Date(timeIntervalSince1970: expires) }
        if item["secure"] as? Bool == true { properties[.secure] = "TRUE" }
        if item["httpOnly"] as? Bool == true { properties[HTTPCookiePropertyKey("HttpOnly")] = "TRUE" }
        if let same = item["sameSite"] as? String { properties[.sameSitePolicy] = same.lowercased() }
        return HTTPCookie(properties: properties)
    }
}

/// Messages from the page, through a weak link (WKUserContentController keeps its handlers)
private final class ForkWebMessages: NSObject, WKScriptMessageHandler {
    weak var page: ForkWebPage?
    init(_ page: ForkWebPage) { self.page = page }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        var event = body
        event["mainFrame"] = message.frameInfo.isMainFrame
        page?.push(event)
    }
}

/// One page: a WKWebView kept in the holder view
final class ForkWebPage: NSObject, WKNavigationDelegate, WKUIDelegate {
    let id = UUID().uuidString
    let owner: String
    let webView: WKWebView
    var lastUse = Date()
    var extraHeaders: [String: String] = [:]
    var credential: URLCredential?
    var handlesDialogs = false
    private var navigationDone: ((Result<Any?, Error>) -> Void)?
    private var navigationTimer: Timer?
    private var navigationWaiters: [(id: Int, done: (Result<Any?, Error>) -> Void)] = []
    private var waiterSerial = 0
    private var temporaryFile: URL?
    private var queue: [[String: Any]] = []
    private var eventWaiter: ((Result<Any?, Error>) -> Void)?
    private var eventTimer: Timer?
    private var dialogs: [Int: (Bool, String?) -> Void] = [:]
    private var dialogSerial = 0
    private var ruleList: WKContentRuleList?

    /// Runs first in every document: console, errors and the bridge for exposeFunction
    private static let boot = """
    (function () {
      if (window.__wrBoot) return; window.__wrBoot = 1;
      var post = function (m) { try { window.webkit.messageHandlers.webrender.postMessage(m); } catch (e) {} };
      var text = function (v) {
        try { if (typeof v === 'string') return v; if (v instanceof Error) return v.stack || String(v); var s = JSON.stringify(v); return s === undefined ? String(v) : s; }
        catch (e) { return String(v); }
      };
      ['log', 'info', 'warn', 'error', 'debug'].forEach(function (level) {
        var original = console[level];
        console[level] = function () {
          var list = Array.prototype.slice.call(arguments);
          post({ type: 'console', level: level, text: list.map(text).join(' ') });
          return original.apply(this, list);
        };
      });
      window.addEventListener('error', function (e) { post({ type: 'pageerror', message: String(e.message || 'error'), stack: (e.error && e.error.stack) || '' }); });
      window.addEventListener('unhandledrejection', function (e) { post({ type: 'pageerror', message: 'Unhandled rejection: ' + text(e.reason), stack: (e.reason && e.reason.stack) || '' }); });
      var serial = 0, waiting = {};
      window.__wrCall = function (name, args) {
        return new Promise(function (resolve, reject) { var id = ++serial; waiting[id] = [resolve, reject]; post({ type: 'call', name: name, args: args, callId: id }); });
      };
      window.__wrResolve = function (id, ok, value) { var w = waiting[id]; if (!w) return; delete waiting[id]; if (ok) w[0](value); else w[1](new Error(value)); };
    })();
    """

    init(owner: String, store: WKWebsiteDataStore, host: UIView, width: Double, height: Double) {
        self.owner = owner
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = store
        configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        let controller = WKUserContentController()
        controller.addUserScript(WKUserScript(source: Self.boot, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        configuration.userContentController = controller
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: max(width, 1), height: max(height, 1)), configuration: configuration)
        super.init()
        controller.add(ForkWebMessages(self), name: "webrender")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        host.addSubview(webView)
    }

    func close() {
        finishNavigation(.failure(ForkWebRender.Failure(message: "the page was closed")))
        for waiter in navigationWaiters { waiter.done(.failure(ForkWebRender.Failure(message: "the page was closed"))) }
        navigationWaiters.removeAll()
        for (_, answer) in dialogs { answer(false, nil) }
        dialogs.removeAll()
        flushEvents(closed: true)
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "webrender")
        webView.removeFromSuperview()
        removeTemporaryFile()
    }

    func resize(width: Double, height: Double) {
        webView.frame = CGRect(x: 0, y: 0, width: max(width, 1), height: max(height, 1))
    }

    // MARK: Loading

    func goto(_ address: String, timeout: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        var text = address.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("/") { text = URL(fileURLWithPath: text).absoluteString }
        guard let url = URL(string: text), url.scheme != nil else {
            done(.failure(ForkWebRender.Failure(message: "not a URL: \(address)"))); return
        }
        beginNavigation(timeout: timeout, done: done)
        if url.isFileURL {
            webView.loadFileURL(url, allowingReadAccessTo: readableRoot(for: url))
        } else {
            var request = URLRequest(url: url)
            for (name, value) in extraHeaders { request.setValue(value, forHTTPHeaderField: name) }
            webView.load(request)
        }
    }

    /// The HTML goes to a hidden file in the script's folder, so its relative images and CSS load
    func setContent(_ html: String, folder: String?, timeout: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        removeTemporaryFile()
        let base = folder.map { URL(fileURLWithPath: $0, isDirectory: true) } ?? FileManager.default.temporaryDirectory
        var file = base.appendingPathComponent(".webrender-\(id.prefix(8)).html")
        if (try? Data(html.utf8).write(to: file)) == nil {
            file = FileManager.default.temporaryDirectory.appendingPathComponent("webrender-\(id.prefix(8)).html")
            do { try Data(html.utf8).write(to: file) } catch { done(.failure(error)); return }
        }
        temporaryFile = file
        beginNavigation(timeout: timeout) { [weak self] result in
            self?.removeTemporaryFile()
            done(result)
        }
        webView.loadFileURL(file, allowingReadAccessTo: readableRoot(for: file))
    }

    func history(_ op: String, timeout: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        switch op {
        case "goBack":
            guard webView.canGoBack else { done(.success(nil)); return }
            beginNavigation(timeout: timeout, done: done)
            webView.goBack()
        case "goForward":
            guard webView.canGoForward else { done(.success(nil)); return }
            beginNavigation(timeout: timeout, done: done)
            webView.goForward()
        default:
            beginNavigation(timeout: timeout, done: done)
            webView.reload()
        }
    }

    /// The next navigation that finishes (a click, a form, a script), like page.waitForNavigation
    func waitForNavigation(timeout: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        waiterSerial += 1
        let serial = waiterSerial
        navigationWaiters.append((serial, done))
        Timer.scheduledTimer(withTimeInterval: max(timeout, 1), repeats: false) { [weak self] _ in
            guard let self, let index = self.navigationWaiters.firstIndex(where: { $0.id == serial }) else { return }
            let waiter = self.navigationWaiters.remove(at: index)
            waiter.done(.failure(ForkWebRender.Failure(message: "no navigation finished in \(Int(timeout)) s")))
        }
    }

    /// Everything under Nyxian's rootfs (the scripts' world) may be read by a local page
    private func readableRoot(for url: URL) -> URL {
        let path = url.standardizedFileURL.path
        if let range = path.range(of: "/rootfs/") {
            return URL(fileURLWithPath: String(path[..<range.upperBound]), isDirectory: true)
        }
        return url.deletingLastPathComponent()
    }

    private func removeTemporaryFile() {
        if let temporaryFile { try? FileManager.default.removeItem(at: temporaryFile) }
        temporaryFile = nil
    }

    private func beginNavigation(timeout: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        finishNavigation(.failure(ForkWebRender.Failure(message: "another navigation started")))
        navigationDone = done
        navigationTimer = Timer.scheduledTimer(withTimeInterval: max(timeout, 1), repeats: false) { [weak self] _ in
            self?.webView.stopLoading()
            self?.finishNavigation(.failure(ForkWebRender.Failure(message: "the page took more than \(Int(timeout)) s to load")))
        }
    }

    private func finishNavigation(_ result: Result<Any?, Error>) {
        navigationTimer?.invalidate()
        navigationTimer = nil
        guard let done = navigationDone else { return }
        navigationDone = nil
        done(result)
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        push(["type": "framenavigated", "url": webView.url?.absoluteString ?? "", "mainFrame": true])
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // document.fonts.ready: text measured with its web fonts before screenshots and PDFs
        webView.callAsyncJavaScript("if (document.fonts) { await document.fonts.ready; } return [location.href, document.title];",
                                    arguments: [:], in: nil, in: .page) { [weak self] result in
            guard let self else { return }
            var info: [String: Any] = ["url": webView.url?.absoluteString ?? "", "title": webView.title ?? ""]
            if case .success(let value) = result, let pair = value as? [Any], pair.count == 2 {
                info["url"] = pair[0]; info["title"] = pair[1]
            }
            self.push(["type": "load", "url": info["url"] ?? "", "mainFrame": true])
            let waiters = self.navigationWaiters
            self.navigationWaiters.removeAll()
            for waiter in waiters { waiter.done(.success(info)) }
            self.finishNavigation(.success(info))
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        push(["type": "requestfailed", "url": webView.url?.absoluteString ?? "", "error": error.localizedDescription])
        finishNavigation(.failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let failed = ((error as NSError).userInfo[NSURLErrorFailingURLStringErrorKey] as? String) ?? ""
        push(["type": "requestfailed", "url": failed, "error": error.localizedDescription])
        finishNavigation(.failure(error))
    }

    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let method = challenge.protectionSpace.authenticationMethod
        if let credential, method == NSURLAuthenticationMethodHTTPBasic || method == NSURLAuthenticationMethodHTTPDigest,
           challenge.previousFailureCount == 0 {
            completionHandler(.useCredential, credential)
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }

    // window.open and target=_blank: reported as "popup" and opened in this page, like a single tab
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        let url = navigationAction.request.url?.absoluteString ?? ""
        push(["type": "popup", "url": url])
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }

    // MARK: Dialogs (alert, confirm, prompt)

    private func dialog(kind: String, message: String, defaultValue: String?, answer: @escaping (Bool, String?) -> Void) {
        dialogSerial += 1
        let serial = dialogSerial
        guard handlesDialogs else { answer(kind == "alert", nil); return }
        dialogs[serial] = answer
        push(["type": "dialog", "id": serial, "kind": kind, "message": message, "defaultValue": defaultValue ?? ""])
        Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            guard let self, let pending = self.dialogs.removeValue(forKey: serial) else { return }
            pending(false, nil)
        }
    }

    func answerDialog(_ serial: Int, accept: Bool, text: String?) {
        dialogs.removeValue(forKey: serial)?(accept, text)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        dialog(kind: "alert", message: message, defaultValue: nil) { _, _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        dialog(kind: "confirm", message: message, defaultValue: nil) { accept, _ in completionHandler(accept) }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        dialog(kind: "prompt", message: prompt, defaultValue: defaultText) { accept, text in
            completionHandler(accept ? (text ?? defaultText ?? "") : nil)
        }
    }

    // MARK: Events (long polling)

    func push(_ event: [String: Any]) {
        queue.append(event)
        if queue.count > 2000 { queue.removeFirst(queue.count - 2000) }
        flushEvents(closed: false)
    }

    func events(wait: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        if let old = eventWaiter { old(.success(["events": [Any](), "closed": false])) }
        eventWaiter = done
        eventTimer?.invalidate()
        if !queue.isEmpty { flushEvents(closed: false); return }
        eventTimer = Timer.scheduledTimer(withTimeInterval: max(min(wait, 25), 0.1), repeats: false) { [weak self] _ in
            self?.flushEvents(closed: false, force: true)
        }
    }

    private func flushEvents(closed: Bool, force: Bool = false) {
        guard let waiter = eventWaiter, (!queue.isEmpty || force || closed) else { return }
        eventWaiter = nil
        eventTimer?.invalidate()
        eventTimer = nil
        let list = queue
        queue.removeAll()
        waiter(.success(["events": list, "closed": closed]))
    }

    // MARK: Scripts

    /// body is the body of an async function; its arguments arrive as __args
    func evaluate(_ body: String, arguments: [Any], done: @escaping (Result<Any?, Error>) -> Void) {
        webView.callAsyncJavaScript(body, arguments: ["__args": arguments], in: nil, in: .page) { result in
            switch result {
            case .success(let value):
                let clean: Any? = (value is NSNull) ? nil : value
                if let clean, !JSONSerialization.isValidJSONObject([clean]) {
                    done(.success(String(describing: clean)))
                } else {
                    done(.success(clean))
                }
            case .failure(let error):
                let info = (error as NSError).userInfo
                let message = info["WKJavaScriptExceptionMessage"] as? String ?? error.localizedDescription
                done(.failure(ForkWebRender.Failure(message: message)))
            }
        }
    }

    func addDocumentScript(_ source: String) {
        guard !source.isEmpty else { return }
        webView.configuration.userContentController.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: false))
    }

    /// window[name](...) in the page calls the script's function (exposeFunction)
    func expose(_ name: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: [name], options: []),
              let quoted = String(data: data, encoding: .utf8) else { return }
        let source = "(function () { var n = \(quoted)[0]; window[n] = function () { return window.__wrCall(n, Array.prototype.slice.call(arguments)); }; })();"
        addDocumentScript(source)
        webView.evaluateJavaScript(source, completionHandler: nil)
    }

    func resolveCall(_ callId: Int, ok: Bool, value: Any?) {
        let payload: [Any] = [callId, ok, value ?? NSNull()]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.fragmentsAllowed]),
              let list = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript("window.__wrResolve.apply(null, \(list));", completionHandler: nil)
    }

    // MARK: Blocking requests (WebKit content rules)

    func blockRequests(types: [String], patterns: [String], done: @escaping (Result<Any?, Error>) -> Void) {
        let controller = webView.configuration.userContentController
        if let ruleList { controller.remove(ruleList) }
        ruleList = nil
        if types.isEmpty && patterns.isEmpty { done(.success(nil)); return }
        let map: [String: String] = ["document": "document", "image": "image", "stylesheet": "style-sheet", "script": "script",
                                     "font": "font", "media": "media", "xhr": "raw", "fetch": "raw", "websocket": "raw",
                                     "other": "raw", "ping": "ping", "popup": "popup"]
        var rules: [[String: Any]] = []
        let kinds = Array(Set(types.compactMap { map[$0.lowercased()] }))
        if !kinds.isEmpty {
            rules.append(["trigger": ["url-filter": ".*", "resource-type": kinds], "action": ["type": "block"]])
        }
        for pattern in patterns where !pattern.isEmpty {
            let escaped = NSRegularExpression.escapedPattern(for: pattern).replacingOccurrences(of: "\\*", with: ".*")
            rules.append(["trigger": ["url-filter": escaped], "action": ["type": "block"]])
        }
        guard let data = try? JSONSerialization.data(withJSONObject: rules), let json = String(data: data, encoding: .utf8) else {
            done(.failure(ForkWebRender.Failure(message: "could not write the rules"))); return
        }
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "webrender-\(id)", encodedContentRuleList: json) { [weak self] list, error in
            guard let self else { return }
            if let list {
                self.ruleList = list
                controller.add(list)
                done(.success(["rules": rules.count]))
            } else {
                done(.failure(error ?? ForkWebRender.Failure(message: "WebKit refused the rules")))
            }
        }
    }

    // MARK: Screenshots and PDFs

    func screenshot(_ c: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) {
        let fullPage = c["fullPage"] as? Bool ?? false
        let jpeg = (c["type"] as? String) == "jpeg"
        let quality = c["quality"] as? Double ?? 80
        let scale = max(min(c["scale"] as? Double ?? 2, 4), 0.25)
        let transparent = c["omitBackground"] as? Bool ?? false
        var clip: CGRect? = nil
        if let box = c["clip"] as? [String: Any], let w = box["width"] as? Double, let h = box["height"] as? Double, w > 0, h > 0 {
            clip = CGRect(x: box["x"] as? Double ?? 0, y: box["y"] as? Double ?? 0, width: w, height: h)
        }
        let original = webView.frame
        let take = { [weak self] in
            guard let self else { return }
            let configuration = WKSnapshotConfiguration()
            configuration.afterScreenUpdates = true
            let region = clip ?? self.webView.bounds
            if clip != nil { configuration.rect = region }
            configuration.snapshotWidth = NSNumber(value: Double(region.width) * scale / Double(self.webView.window?.screen.scale ?? 2))
            self.webView.takeSnapshot(with: configuration) { image, error in
                self.webView.frame = original
                if transparent { self.webView.evaluateJavaScript("var s = document.getElementById('__wr_clear'); if (s) s.remove();", completionHandler: nil) }
                guard let image else { done(.failure(error ?? ForkWebRender.Failure(message: "no screenshot"))); return }
                let data = jpeg ? image.jpegData(compressionQuality: max(min(quality, 100), 1) / 100) : image.pngData()
                guard let data else { done(.failure(ForkWebRender.Failure(message: "could not encode the image"))); return }
                done(.success(["data": data.base64EncodedString(), "width": image.size.width * image.scale, "height": image.size.height * image.scale]))
            }
        }
        let prepare = { [weak self] in
            guard let self else { return }
            guard fullPage || clip != nil else { take(); return }
            self.webView.evaluateJavaScript("Math.max(document.documentElement.scrollHeight, document.body ? document.body.scrollHeight : 0)") { value, _ in
                let page = (value as? Double) ?? Double(original.height)
                let needed = clip.map { Double($0.maxY) } ?? page
                let height = min(max(fullPage ? page : needed, Double(original.height)), 16000)
                self.webView.frame = CGRect(x: 0, y: 0, width: original.width, height: CGFloat(height))
                // let WebKit lay out and draw the taller page before the snapshot (needs proper testing)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { take() }
            }
        }
        if transparent {
            let css = "var s = document.createElement('style'); s.id = '__wr_clear'; s.textContent = 'html, body { background: transparent !important; }'; document.documentElement.appendChild(s);"
            webView.evaluateJavaScript(css) { _, _ in prepare() }
        } else {
            prepare()
        }
    }

    private static let paperSizes: [String: CGSize] = [
        "a3": CGSize(width: 841.89, height: 1190.55), "a4": CGSize(width: 595.28, height: 841.89),
        "a5": CGSize(width: 419.53, height: 595.28), "letter": CGSize(width: 612, height: 792),
        "legal": CGSize(width: 612, height: 1008), "tabloid": CGSize(width: 792, height: 1224),
    ]

    /// CSS lengths to PDF points: px (96 per inch), in, cm, mm, pt; plain numbers are px
    static func points(_ value: Any?) -> CGFloat {
        if let number = value as? Double { return CGFloat(number * 0.75) }
        guard let text = (value as? String)?.lowercased().trimmingCharacters(in: .whitespaces), !text.isEmpty else { return 0 }
        let units: [(String, Double)] = [("px", 0.75), ("in", 72), ("cm", 72 / 2.54), ("mm", 72 / 25.4), ("pt", 1)]
        for (unit, factor) in units where text.hasSuffix(unit) {
            return CGFloat((Double(text.dropLast(unit.count).trimmingCharacters(in: .whitespaces)) ?? 0) * factor)
        }
        return CGFloat((Double(text) ?? 0) * 0.75)
    }

    /// "1-3, 5" to page indexes (0-based); empty means all
    private static func pageRanges(_ text: String?, count: Int) -> [Int] {
        guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else { return Array(0..<count) }
        var out: [Int] = []
        for part in text.split(separator: ",") {
            let bounds = part.split(separator: "-").map { Int($0.trimmingCharacters(in: .whitespaces)) }
            let first = (bounds.first ?? nil) ?? 1
            let last = bounds.count > 1 ? ((bounds[1] ?? nil) ?? count) : first
            if first <= last {
                for page in first...last where page >= 1 && page <= count && !out.contains(page - 1) { out.append(page - 1) }
            }
        }
        return out.isEmpty ? Array(0..<count) : out
    }

    func pdf(_ c: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) {
        let printBackground = c["printBackground"] as? Bool ?? false
        let css = printBackground
            ? "var s = document.createElement('style'); s.id = '__wr_print'; s.textContent = '* { -webkit-print-color-adjust: exact !important; print-color-adjust: exact !important; }'; document.documentElement.appendChild(s);"
            : ""
        let finish = { [weak self] (result: Result<Any?, Error>) in
            if printBackground { self?.webView.evaluateJavaScript("var s = document.getElementById('__wr_print'); if (s) s.remove();", completionHandler: nil) }
            done(result)
        }
        let render = { [weak self] in
            guard let self else { return }
            if c["singlePage"] as? Bool == true {
                self.webView.createPDF(configuration: WKPDFConfiguration()) { result in
                    switch result {
                    case .success(let data): finish(.success(["data": data.base64EncodedString(), "pages": 1]))
                    case .failure(let error): finish(.failure(error))
                    }
                }
                return
            }
            self.webView.evaluateJavaScript("[document.title, location.href]") { value, _ in
                let pair = value as? [Any] ?? []
                finish(self.pagedPDF(c, title: pair.first as? String ?? "", url: pair.count > 1 ? (pair[1] as? String ?? "") : ""))
            }
        }
        if css.isEmpty { render() } else { webView.evaluateJavaScript(css) { _, _ in render() } }
    }

    private func pagedPDF(_ c: [String: Any], title: String, url: String) -> Result<Any?, Error> {
        var paper = Self.paperSizes[(c["format"] as? String ?? "a4").lowercased()] ?? CGSize(width: 595.28, height: 841.89)
        if c["width"] != nil || c["height"] != nil {
            paper = CGSize(width: Self.points(c["width"] ?? 816.0), height: Self.points(c["height"] ?? 1056.0))
        }
        if c["landscape"] as? Bool == true { paper = CGSize(width: paper.height, height: paper.width) }
        let margin = c["margin"] as? [String: Any] ?? [:]
        let insets = UIEdgeInsets(top: Self.points(margin["top"]), left: Self.points(margin["left"]),
                                  bottom: Self.points(margin["bottom"]), right: Self.points(margin["right"]))
        let paperRect = CGRect(origin: .zero, size: paper)
        let printable = paperRect.inset(by: insets)
        guard printable.width > 10, printable.height > 10 else {
            return .failure(ForkWebRender.Failure(message: "the margins leave no room on the page"))
        }
        let renderer = ForkPrintRenderer()
        if c["displayHeaderFooter"] as? Bool == true {
            renderer.header = ForkPrintRenderer.template(c["headerTemplate"] as? String ?? "")
            renderer.footer = ForkPrintRenderer.template(c["footerTemplate"] as? String ?? "")
            renderer.headerHeight = insets.top
            renderer.footerHeight = insets.bottom
            renderer.values = ["title": title, "url": url,
                               "date": DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .none)]
        }
        renderer.addPrintFormatter(webView.viewPrintFormatter(), startingAtPageAt: 0)
        renderer.setValue(NSValue(cgRect: paperRect), forKey: "paperRect")
        renderer.setValue(NSValue(cgRect: printable), forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, paperRect, nil)
        let count = max(renderer.numberOfPages, 1)
        renderer.total = count
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: count))
        let chosen = Self.pageRanges(c["pageRanges"] as? String, count: count)
        for index in chosen {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: index, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        return .success(["data": (data as Data).base64EncodedString(), "pages": chosen.count])
    }
}

/// Paged PDFs with puppeteer-like header and footer templates (text only)
final class ForkPrintRenderer: UIPrintPageRenderer {
    var header = ""
    var footer = ""
    var values: [String: String] = [:]
    var total = 1

    /// The template's HTML to text with {{pageNumber}}, {{totalPages}}, {{title}}, {{url}} and {{date}}
    static func template(_ html: String) -> String {
        var text = html
        let keys: [String] = ["pageNumber", "totalPages", "title", "url", "date"]
        for key in keys {
            let pattern = "<([a-zA-Z]+)[^>]*class=[\"'][^\"']*\\b\(key)\\b[^\"']*[\"'][^>]*>\\s*</\\1>"
            if let re = try? NSRegularExpression(pattern: pattern) {
                text = re.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "{{\(key)}}")
            }
        }
        if let tags = try? NSRegularExpression(pattern: "<[^>]+>") {
            text = tags.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: " ")
        }
        text = text.replacingOccurrences(of: "&nbsp;", with: " ").replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
        return text.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" }).joined(separator: " ")
    }

    private func fill(_ template: String, page: Int) -> String {
        var text = template.replacingOccurrences(of: "{{pageNumber}}", with: "\(page + 1)")
            .replacingOccurrences(of: "{{totalPages}}", with: "\(total)")
        for (key, value) in values { text = text.replacingOccurrences(of: "{{\(key)}}", with: value) }
        return text
    }

    private func draw(_ text: String, in rect: CGRect) {
        guard !text.isEmpty, rect.height > 4 else { return }
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8), .foregroundColor: UIColor.darkGray, .paragraphStyle: style]
        let size = (text as NSString).boundingRect(with: CGSize(width: rect.width - 40, height: rect.height), options: .usesLineFragmentOrigin, attributes: attributes, context: nil).size
        let box = CGRect(x: rect.minX + 20, y: rect.midY - size.height / 2, width: rect.width - 40, height: size.height)
        (text as NSString).draw(in: box, withAttributes: attributes)
    }

    override func drawHeaderForPage(at pageIndex: Int, in headerRect: CGRect) {
        draw(fill(header, page: pageIndex), in: headerRect)
    }

    override func drawFooterForPage(at pageIndex: Int, in footerRect: CGRect) {
        draw(fill(footer, page: pageIndex), in: footerRect)
    }
}

extension ForkWebRender {
    static let moduleSource = #"""
// nyxian-browser 1.1.0 (fork doctoralvarez/Nyxian, 2026-12-27 16:37 America/Mazatlan)
// A puppeteer-like browser for Node scripts on iOS: pages are WKWebViews inside Nyxian (no Chromium).
//   const puppeteer = require('nyxian-browser');
//   const browser = await puppeteer.launch();
//   const page = await browser.newPage();
//   page.on('console', (m) => console.log('page:', m.text()));
//   await page.goto('https://example.com');
//   await page.screenshot({ path: 'pagina.png', fullPage: true });
//   await page.pdf({ path: 'pagina.pdf', format: 'A4', printBackground: true });
//   await browser.close();
// 1.1.0: cookies, events (console, pageerror, dialog, load, framenavigated, popup, requestfailed), dialogs,
//   exposeFunction, evaluateOnNewDocument, goBack/goForward/reload, waitForNavigation, element handles
//   ($, $$, $x, click, type, boundingBox, screenshot), keyboard and mouse, hover, focus, select, emulate
//   (devices), setExtraHTTPHeaders, authenticate, setJavaScriptEnabled, blockRequests (and
//   setRequestInterception with a list of blocked types), networkLog, metrics, PDF header/footer and ranges.
// Needs proper testing.
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const EventEmitter = require('events');

const ADDRESS = process.env.NYXIAN_WEBRENDER;
const TOKEN = process.env.NYXIAN_WEBRENDER_TOKEN;

async function call(op, fields) {
  if (!ADDRESS || !TOKEN) {
    throw new Error('nyxian-browser only works inside Nyxian (open the Shell or run the script from Nyxian)');
  }
  let response;
  try {
    response = await fetch(ADDRESS + '/cmd', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(Object.assign({ token: TOKEN, op }, fields || {})),
    });
  } catch (e) {
    throw new Error('Nyxian did not answer (is it open and in the foreground?): ' + (e.cause ? e.cause.message : e.message));
  }
  const reply = await response.json().catch(() => ({ ok: false, error: 'bad reply from Nyxian' }));
  if (!reply.ok) throw new Error(reply.error || ('Nyxian error ' + response.status));
  return reply.result;
}

function sleep(ms) { return new Promise((r) => setTimeout(r, ms)); }

function toURL(target) {
  if (/^[a-z][a-z0-9+.-]*:/i.test(target)) return target;
  return 'file://' + path.resolve(target).split(path.sep).map(encodeURIComponent).join('/');
}

function functionBody(fn, args) {
  if (typeof fn === 'function') {
    return { body: 'return await (' + fn.toString() + ')(...__args);', args };
  }
  return { body: 'return await (0, eval)(' + JSON.stringify(String(fn)) + ');', args: [] };
}

function save(result, options) {
  const buffer = Buffer.from(result.data, 'base64');
  if (options && options.path) fs.writeFileSync(options.path, buffer);
  if (options && options.encoding === 'base64') return result.data;
  return buffer;
}

const KEYS = {
  Enter: { key: 'Enter', code: 'Enter', keyCode: 13 }, Tab: { key: 'Tab', code: 'Tab', keyCode: 9 },
  Escape: { key: 'Escape', code: 'Escape', keyCode: 27 }, Backspace: { key: 'Backspace', code: 'Backspace', keyCode: 8 },
  Delete: { key: 'Delete', code: 'Delete', keyCode: 46 }, Space: { key: ' ', code: 'Space', keyCode: 32 },
  ArrowUp: { key: 'ArrowUp', code: 'ArrowUp', keyCode: 38 }, ArrowDown: { key: 'ArrowDown', code: 'ArrowDown', keyCode: 40 },
  ArrowLeft: { key: 'ArrowLeft', code: 'ArrowLeft', keyCode: 37 }, ArrowRight: { key: 'ArrowRight', code: 'ArrowRight', keyCode: 39 },
  Home: { key: 'Home', code: 'Home', keyCode: 36 }, End: { key: 'End', code: 'End', keyCode: 35 },
  PageUp: { key: 'PageUp', code: 'PageUp', keyCode: 33 }, PageDown: { key: 'PageDown', code: 'PageDown', keyCode: 34 },
};

const MOBILE_UA = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';
const devices = {
  'iPhone 15': { viewport: { width: 393, height: 852, deviceScaleFactor: 3, isMobile: true, hasTouch: true }, userAgent: MOBILE_UA },
  'iPhone 15 Pro Max': { viewport: { width: 430, height: 932, deviceScaleFactor: 3, isMobile: true, hasTouch: true }, userAgent: MOBILE_UA },
  'iPad Pro 13': { viewport: { width: 1032, height: 1376, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
    userAgent: 'Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' },
  'Desktop': { viewport: { width: 1440, height: 900, deviceScaleFactor: 2, isMobile: false, hasTouch: false },
    userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15' },
};
devices['iPhone 13'] = devices['iPhone 15'];
devices['iPad Pro'] = devices['iPad Pro 13'];

class ConsoleMessage {
  constructor(e) { this._e = e; }
  type() { return this._e.level === 'warn' ? 'warning' : this._e.level; }
  text() { return this._e.text; }
  args() { return [this._e.text]; }
}

class Dialog {
  constructor(page, e) { this._page = page; this._e = e; this._done = false; }
  type() { return this._e.kind; }
  message() { return this._e.message; }
  defaultValue() { return this._e.defaultValue || ''; }
  async accept(text) { if (this._done) return; this._done = true; await this._page._call('dialog', { id: this._e.id, accept: true, text: text === undefined ? null : String(text) }); }
  async dismiss() { if (this._done) return; this._done = true; await this._page._call('dialog', { id: this._e.id, accept: false }); }
}

class ElementHandle {
  constructor(page, mark) { this._page = page; this._mark = mark; this._selector = '[data-wr-handle="' + mark + '"]'; }
  _run(fn, ...args) {
    return this._page.evaluate((sel, src, rest) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('The element is no longer in the page');
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, this._selector, fn.toString(), args);
  }
  evaluate(fn, ...args) { return this._run(fn, ...args); }
  async $(selector) { return this._page._markOne(selector, this._selector); }
  async $$(selector) { return this._page._markAll(selector, this._selector); }
  async $eval(selector, fn, ...args) {
    return this._page.evaluate((root, sel, src, rest) => {
      const base = document.querySelector(root); const el = base && base.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, this._selector, selector, fn.toString(), args);
  }
  click(options) { return this._page.click(this._selector, options); }
  hover() { return this._page.hover(this._selector); }
  focus() { return this._page.focus(this._selector); }
  type(text, options) { return this._page.type(this._selector, text, options); }
  press(key) { return this.focus().then(() => this._page.keyboard.press(key)); }
  select(...values) { return this._page.select(this._selector, ...values); }
  async getProperty(name) { const value = await this._run((el, n) => el[n], name); return { jsonValue: async () => value }; }
  async jsonValue() { return this._run((el) => el.outerHTML); }
  async boundingBox() {
    return this._run((el) => {
      const r = el.getBoundingClientRect();
      if (!r.width && !r.height) return null;
      return { x: r.left + window.scrollX, y: r.top + window.scrollY, width: r.width, height: r.height };
    });
  }
  async isVisible() { return this._run((el) => { const r = el.getBoundingClientRect(); const s = getComputedStyle(el); return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none'; }); }
  async scrollIntoView() { await this._run((el) => el.scrollIntoView({ block: 'center' })); }
  async screenshot(options) {
    const box = await this.boundingBox();
    if (!box) throw new Error('The element has no size, so it cannot be captured');
    return this._page.screenshot(Object.assign({}, options, { clip: box }));
  }
  async dispose() { await this._run((el) => el.removeAttribute('data-wr-handle')).catch(() => {}); }
}

class Page extends EventEmitter {
  constructor(browser, id, viewport) {
    super();
    this._browser = browser;
    this._id = id;
    this._viewport = viewport;
    this._url = 'about:blank';
    this._timeout = 30000;
    this._exposed = new Map();
    this._polling = false;
    this._closed = false;
    this._marks = 0;
    const page = this;
    this.keyboard = {
      async type(text, options) {
        for (const ch of String(text)) {
          await page.evaluate((c) => {
            const el = document.activeElement || document.body;
            const opts = { key: c, bubbles: true, cancelable: true };
            el.dispatchEvent(new KeyboardEvent('keydown', opts));
            el.dispatchEvent(new KeyboardEvent('keypress', opts));
            if ('value' in el) { el.value += c; el.dispatchEvent(new InputEvent('input', { data: c, bubbles: true })); }
            else if (el.isContentEditable) { document.execCommand('insertText', false, c); }
            el.dispatchEvent(new KeyboardEvent('keyup', opts));
          }, ch);
          if (options && options.delay) await sleep(options.delay);
        }
      },
      async press(name) {
        const info = KEYS[name] || { key: name, code: name, keyCode: name.length === 1 ? name.toUpperCase().charCodeAt(0) : 0 };
        await page.evaluate((k) => {
          const el = document.activeElement || document.body;
          const opts = { key: k.key, code: k.code, keyCode: k.keyCode, which: k.keyCode, bubbles: true, cancelable: true };
          const go = el.dispatchEvent(new KeyboardEvent('keydown', opts));
          el.dispatchEvent(new KeyboardEvent('keypress', opts));
          if (go && k.key === 'Enter' && el.form) { if (el.form.requestSubmit) el.form.requestSubmit(); else el.form.submit(); }
          if (go && k.key === 'Backspace' && 'value' in el) { el.value = el.value.slice(0, -1); el.dispatchEvent(new Event('input', { bubbles: true })); }
          if (go && k.key.length === 1 && 'value' in el) { el.value += k.key; el.dispatchEvent(new Event('input', { bubbles: true })); }
          el.dispatchEvent(new KeyboardEvent('keyup', opts));
        }, info);
      },
      async down(name) { await page.evaluate((k) => (document.activeElement || document.body).dispatchEvent(new KeyboardEvent('keydown', { key: k, bubbles: true })), name); },
      async up(name) { await page.evaluate((k) => (document.activeElement || document.body).dispatchEvent(new KeyboardEvent('keyup', { key: k, bubbles: true })), name); },
      async sendCharacter(c) { await page.keyboard.type(c); },
    };
    this.mouse = {
      x: 0, y: 0,
      async move(x, y) {
        this.x = x; this.y = y;
        await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mousemove', { clientX: px, clientY: py, bubbles: true })); }, x, y);
      },
      async click(x, y, options) {
        this.x = x; this.y = y;
        await page.evaluate((px, py, count) => {
          const el = document.elementFromPoint(px, py);
          if (!el) throw new Error('Nothing at ' + px + ',' + py);
          const opts = { clientX: px, clientY: py, bubbles: true, cancelable: true, view: window };
          for (let i = 0; i < count; i++) {
            el.dispatchEvent(new PointerEvent('pointerdown', opts)); el.dispatchEvent(new MouseEvent('mousedown', opts));
            el.dispatchEvent(new PointerEvent('pointerup', opts)); el.dispatchEvent(new MouseEvent('mouseup', opts));
            el.dispatchEvent(new MouseEvent('click', Object.assign({ detail: i + 1 }, opts)));
          }
          if (count === 2) el.dispatchEvent(new MouseEvent('dblclick', opts));
        }, x, y, (options && options.clickCount) || 1);
      },
      async down() { await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mousedown', { clientX: px, clientY: py, bubbles: true })); }, this.x, this.y); },
      async up() { await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mouseup', { clientX: px, clientY: py, bubbles: true })); }, this.x, this.y); },
      async wheel(options) { await page.evaluate((dx, dy) => window.scrollBy(dx, dy), (options && options.deltaX) || 0, (options && options.deltaY) || 0); },
    };
    this.touchscreen = { async tap(x, y) { await page.mouse.click(x, y); } };
  }

  _call(op, fields) { return call(op, Object.assign({ page: this._id }, fields || {})); }
  setDefaultTimeout(ms) { this._timeout = ms; }
  setDefaultNavigationTimeout(ms) { this._timeout = ms; }
  browser() { return this._browser; }
  mainFrame() { return this; }
  frames() { return [this]; }
  async bringToFront() {}

  // events: start listening when the script asks for page events
  on(name, listener) {
    super.on(name, listener);
    if (name === 'dialog') this._call('dialogMode', { handled: true }).catch(() => {});
    if (name === 'request' && !this._warnedRequest) {
      this._warnedRequest = true;
      process.emitWarning('nyxian-browser: page.on("request") is not available (WebKit has no request interception); use page.blockRequests({ resourceTypes, urlPatterns }) or page.networkLog().');
    }
    this._startPolling();
    return this;
  }
  once(name, listener) {
    const wrapper = (...a) => { this.off(name, wrapper); listener(...a); };
    return this.on(name, wrapper);
  }
  _startPolling() {
    if (this._polling || this._closed) return;
    this._polling = true;
    (async () => {
      while (this._polling && !this._closed) {
        let batch;
        try { batch = await this._call('events', { wait: 15 }); } catch (e) { if (this._closed) break; await sleep(500); continue; }
        for (const e of batch.events || []) await this._dispatch(e);
        if (batch.closed) break;
      }
      this._polling = false;
    })();
  }
  async _dispatch(e) {
    switch (e.type) {
      case 'console': this.emit('console', new ConsoleMessage(e)); break;
      case 'pageerror': { const err = new Error(e.message); err.stack = e.stack || e.message; this.emit('pageerror', err); break; }
      case 'dialog': {
        const d = new Dialog(this, e);
        if (this.listenerCount('dialog')) this.emit('dialog', d); else await d.dismiss();
        break;
      }
      case 'load': this._url = e.url; this.emit('domcontentloaded'); this.emit('load'); break;
      case 'framenavigated': this._url = e.url; this.emit('framenavigated', this); break;
      case 'popup': this.emit('popup', { url: () => e.url }); break;
      case 'requestfailed': this.emit('requestfailed', { url: () => e.url, failure: () => ({ errorText: e.error }) }); break;
      case 'call': {
        const fn = this._exposed.get(e.name);
        let ok = true;
        let value = null;
        try {
          if (!fn) { ok = false; value = 'no function ' + e.name; } else { value = await fn(...(e.args || [])); }
        } catch (err) { ok = false; value = err && err.message ? err.message : String(err); }
        await this._call('resolveCall', { callId: e.callId, ok, value: value === undefined ? null : value }).catch(() => {});
        break;
      }
      default: break;
    }
  }

  async goto(target, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('goto', { url: toURL(target), timeout });
    this._url = info.url;
    await this._afterNavigation(options);
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async _afterNavigation(options) {
    const until = options && options.waitUntil;
    const list = Array.isArray(until) ? until : [until];
    if (list.includes('networkidle0') || list.includes('networkidle2')) await this.waitForNetworkIdle({ idleTime: 500 }).catch(() => {});
  }
  async setContent(html, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('setContent', { html: String(html), cwd: (options && options.baseDir) || process.cwd(), timeout });
    this._url = info.url;
    await this._afterNavigation(options);
  }
  async goBack(options) { return this._call('goBack', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async goForward(options) { return this._call('goForward', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async reload(options) { return this._call('reload', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async waitForNavigation(options) {
    const info = await this._call('waitForNavigation', { timeout: ((options && options.timeout) || this._timeout) / 1000 });
    this._url = info.url;
    await this._afterNavigation(options);
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async waitForNetworkIdle(options) {
    const idle = (options && options.idleTime) || 500;
    const end = Date.now() + ((options && options.timeout) || this._timeout);
    let last = -1;
    let since = Date.now();
    while (Date.now() < end) {
      const count = await this.evaluate(() => performance.getEntriesByType('resource').length);
      if (count !== last) { last = count; since = Date.now(); } else if (Date.now() - since >= idle) return;
      await sleep(100);
    }
    throw new Error('waitForNetworkIdle timed out');
  }
  url() { return this._url; }
  async title() { return this.evaluate(() => document.title); }
  async content() { return this.evaluate(() => '<!DOCTYPE html>' + document.documentElement.outerHTML); }

  async evaluate(fn, ...args) {
    const script = functionBody(fn, args);
    return this._call('evaluate', { body: script.body, args: script.args });
  }
  async evaluateHandle(fn, ...args) { return this.evaluate(fn, ...args); }
  async evaluateOnNewDocument(fn, ...args) {
    const source = typeof fn === 'function' ? '(' + fn.toString() + ')(...' + JSON.stringify(args) + ');' : String(fn);
    await this._call('evaluateOnNewDocument', { source });
  }
  async exposeFunction(name, fn) {
    this._exposed.set(name, fn);
    await this._call('expose', { name });
    this._startPolling();
  }
  async addScriptTag(options) {
    const code = options.content || (options.path ? fs.readFileSync(options.path, 'utf8') : null);
    await this.evaluate((src, url) => new Promise((resolve, reject) => {
      const s = document.createElement('script');
      if (src) { s.textContent = src; document.head.appendChild(s); resolve(); } else {
        s.src = url; s.onload = () => resolve(); s.onerror = () => reject(new Error('could not load ' + url)); document.head.appendChild(s);
      }
    }), code, options.url || null);
  }
  async addStyleTag(options) {
    const css = options.content || (options.path ? fs.readFileSync(options.path, 'utf8') : null);
    await this.evaluate((text, url) => new Promise((resolve) => {
      if (text) { const s = document.createElement('style'); s.textContent = text; document.head.appendChild(s); resolve(); } else {
        const l = document.createElement('link'); l.rel = 'stylesheet'; l.href = url; l.onload = () => resolve(); l.onerror = () => resolve(); document.head.appendChild(l);
      }
    }), css, options.url || null);
  }

  // element handles: the element gets a mark attribute the handle finds it by
  async _markOne(selector, root) {
    const mark = 'h' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex');
    const found = await this.evaluate((sel, m, r) => {
      const base = r ? document.querySelector(r) : document;
      const el = base && base.querySelector(sel);
      if (!el) return false;
      el.setAttribute('data-wr-handle', m);
      return true;
    }, selector, mark, root || null);
    return found ? new ElementHandle(this, mark) : null;
  }
  async _markAll(selector, root) {
    const prefix = 'h' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex') + '_';
    const count = await this.evaluate((sel, p, r) => {
      const base = r ? document.querySelector(r) : document;
      if (!base) return 0;
      const list = base.querySelectorAll(sel);
      list.forEach((el, i) => el.setAttribute('data-wr-handle', p + i));
      return list.length;
    }, selector, prefix, root || null);
    return Array.from({ length: count }, (_, i) => new ElementHandle(this, prefix + i));
  }
  $(selector) { return this._markOne(selector, null); }
  $$(selector) { return this._markAll(selector, null); }
  async $x(expression) {
    const prefix = 'x' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex') + '_';
    const count = await this.evaluate((xp, p) => {
      const r = document.evaluate(xp, document, null, XPathResult.ORDERED_NODE_SNAPSHOT_TYPE, null);
      let n = 0;
      for (let i = 0; i < r.snapshotLength; i++) { const el = r.snapshotItem(i); if (el.setAttribute) { el.setAttribute('data-wr-handle', p + n); n++; } }
      return n;
    }, expression, prefix);
    return Array.from({ length: count }, (_, i) => new ElementHandle(this, prefix + i));
  }
  async $eval(selector, fn, ...args) {
    return this.evaluate((sel, src, rest) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, selector, fn.toString(), args);
  }
  async $$eval(selector, fn, ...args) {
    return this.evaluate((sel, src, rest) => (0, eval)('(' + src + ')')(Array.from(document.querySelectorAll(sel)), ...rest),
      selector, fn.toString(), args);
  }
  async waitForSelector(selector, options) {
    const timeout = (options && options.timeout) || this._timeout;
    const visible = options && options.visible;
    const hidden = options && options.hidden;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const state = await this.evaluate((sel) => {
        const el = document.querySelector(sel);
        if (!el) return 'none';
        const r = el.getBoundingClientRect(); const s = getComputedStyle(el);
        return (r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none') ? 'visible' : 'hidden';
      }, selector);
      if (hidden && state !== 'visible') return null;
      if (!hidden && state !== 'none' && (!visible || state === 'visible')) return this.$(selector);
      await sleep(100);
    }
    throw new Error('waitForSelector: ' + selector + ' did not appear in ' + timeout + ' ms');
  }
  async waitForXPath(expression, options) {
    const end = Date.now() + ((options && options.timeout) || this._timeout);
    while (Date.now() < end) {
      const list = await this.$x(expression);
      if (list.length) return list[0];
      await sleep(100);
    }
    throw new Error('waitForXPath: ' + expression + ' did not appear');
  }
  async waitForFunction(fn, options, ...args) {
    const timeout = (options && options.timeout) || this._timeout;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const value = await this.evaluate(fn, ...args);
      if (value) return value;
      await sleep((options && typeof options.polling === 'number') ? options.polling : 100);
    }
    throw new Error('waitForFunction timed out after ' + timeout + ' ms');
  }
  waitForTimeout(ms) { return sleep(ms); }
  async click(selector, options) {
    await this.evaluate((sel, count) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.scrollIntoView({ block: 'center' });
      const r = el.getBoundingClientRect();
      const opts = { clientX: r.left + r.width / 2, clientY: r.top + r.height / 2, bubbles: true, cancelable: true, view: window };
      for (let i = 0; i < count; i++) {
        el.dispatchEvent(new PointerEvent('pointerdown', opts)); el.dispatchEvent(new MouseEvent('mousedown', opts));
        if (el.focus) el.focus();
        el.dispatchEvent(new PointerEvent('pointerup', opts)); el.dispatchEvent(new MouseEvent('mouseup', opts));
        el.click();
      }
    }, selector, (options && options.clickCount) || 1);
  }
  async tap(selector) { return this.click(selector); }
  async hover(selector) {
    await this.evaluate((sel) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      const r = el.getBoundingClientRect();
      const opts = { clientX: r.left + r.width / 2, clientY: r.top + r.height / 2, bubbles: true };
      ['pointerover', 'pointerenter', 'mouseover', 'mouseenter', 'mousemove'].forEach((t) => el.dispatchEvent(t.startsWith('pointer') ? new PointerEvent(t, opts) : new MouseEvent(t, opts)));
    }, selector);
  }
  async focus(selector) {
    await this.evaluate((sel) => { const el = document.querySelector(sel); if (!el) throw new Error('No element matches ' + sel); el.focus(); }, selector);
  }
  async type(selector, text, options) {
    await this.focus(selector);
    await this.keyboard.type(text, options);
    await this.evaluate((sel) => { const el = document.querySelector(sel); if (el) el.dispatchEvent(new Event('change', { bubbles: true })); }, selector);
  }
  async select(selector, ...values) {
    return this.evaluate((sel, list) => {
      const el = document.querySelector(sel);
      if (!el || el.tagName !== 'SELECT') throw new Error('No <select> matches ' + sel);
      const chosen = [];
      for (const o of el.options) { o.selected = list.includes(o.value); if (o.selected) chosen.push(o.value); }
      el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true }));
      return chosen;
    }, selector, values);
  }
  async setViewport(viewport) {
    this._viewport = Object.assign({}, this._viewport, viewport);
    await this._call('setViewport', { width: this._viewport.width, height: this._viewport.height });
  }
  viewport() { return this._viewport; }
  async setUserAgent(userAgent) { await this._call('setUserAgent', { userAgent }); }
  async emulate(device) {
    await this.setViewport(device.viewport);
    if (device.userAgent) await this.setUserAgent(device.userAgent);
  }
  async setExtraHTTPHeaders(headers) { await this._call('setExtraHTTPHeaders', { headers }); }
  async authenticate(credentials) { await this._call('authenticate', credentials || {}); }
  async setJavaScriptEnabled(enabled) { await this._call('setJavaScriptEnabled', { enabled: !!enabled }); }
  async setCacheEnabled() {}
  async blockRequests(options) {
    return this._call('blockRequests', { resourceTypes: (options && options.resourceTypes) || [], urlPatterns: (options && options.urlPatterns) || [] });
  }
  // puppeteer's interception can not be done in WebKit; this blocks the types named in options.block
  async setRequestInterception(on, options) {
    if (!on) return this.blockRequests({});
    const types = (options && options.block) || ['image', 'font', 'media'];
    return this.blockRequests({ resourceTypes: types });
  }
  async cookies(...urls) { return call('cookies', { browser: this._browser._id, urls: urls.length ? urls : [this._url] }); }
  async setCookie(...cookies) {
    const list = cookies.map((c) => ((c.url || c.domain) ? c : Object.assign({ url: this._url }, c)));
    await call('setCookie', { browser: this._browser._id, cookies: list });
  }
  async deleteCookie(...cookies) { await call('deleteCookie', { browser: this._browser._id, cookies }); }
  async networkLog() {
    return this.evaluate(() => performance.getEntriesByType('resource').map((r) => ({
      url: r.name, type: r.initiatorType, duration: Math.round(r.duration), size: r.transferSize || r.encodedBodySize || 0,
    })));
  }
  async metrics() {
    return this.evaluate(() => {
      const n = performance.getEntriesByType('navigation')[0] || {};
      return { Timestamp: performance.now() / 1000, Nodes: document.getElementsByTagName('*').length,
        DomContentLoaded: n.domContentLoadedEventEnd || 0, LoadEventEnd: n.loadEventEnd || 0 };
    });
  }
  async emulateMediaType(type) {
    // print styles: rules inside @media print are copied out so screenshots can use them too
    if (type !== 'print') return;
    await this.evaluate(() => {
      for (const sheet of Array.from(document.styleSheets)) {
        let rules;
        try { rules = sheet.cssRules; } catch (e) { continue; }
        for (const rule of Array.from(rules)) {
          if (rule.media && Array.from(rule.media).includes('print')) {
            const s = document.createElement('style'); s.textContent = Array.from(rule.cssRules).map((r) => r.cssText).join('\n'); document.head.appendChild(s);
          }
        }
      }
    });
  }

  async screenshot(options) {
    options = options || {};
    const type = options.type || (options.path && /\.jpe?g$/i.test(options.path) ? 'jpeg' : 'png');
    const scale = this._viewport.deviceScaleFactor || 2;
    const fields = { fullPage: !!options.fullPage, type, quality: options.quality || 80, scale, omitBackground: !!options.omitBackground };
    if (options.clip) fields.clip = options.clip;
    const result = await this._call('screenshot', fields);
    return save(result, options);
  }
  async pdf(options) {
    options = options || {};
    const fields = {
      format: options.format || 'A4',
      landscape: !!options.landscape,
      margin: options.margin || {},
      singlePage: !!options.singlePage,
      printBackground: !!options.printBackground,
      displayHeaderFooter: !!options.displayHeaderFooter,
      headerTemplate: options.headerTemplate || '',
      footerTemplate: options.footerTemplate || '',
      pageRanges: options.pageRanges || '',
    };
    if (options.width) fields.width = options.width;
    if (options.height) fields.height = options.height;
    if (fields.displayHeaderFooter && !options.margin) fields.margin = { top: '1.5cm', bottom: '1.5cm', left: '1cm', right: '1cm' };
    const result = await this._call('pdf', fields);
    return save(result, options);
  }
  async close() {
    this._closed = true;
    this._polling = false;
    await this._call('close').catch(() => {});
    this._browser._pages.delete(this);
    this.emit('close');
  }
  isClosed() { return this._closed; }
}

class Browser extends EventEmitter {
  constructor(options) {
    super();
    this._id = crypto.randomUUID();
    this._pages = new Set();
    this._connected = true;
    const fallback = { width: 800, height: 600, deviceScaleFactor: 2 };
    const given = options && options.defaultViewport;
    this._defaultViewport = given === null ? fallback : Object.assign(fallback, given || {});
  }
  async newPage() {
    const v = this._defaultViewport;
    const result = await call('newPage', { browser: this._id, width: v.width, height: v.height });
    const page = new Page(this, result.page, Object.assign({}, v));
    this._pages.add(page);
    this.emit('targetcreated', page);
    return page;
  }
  async pages() { return Array.from(this._pages); }
  async version() { return 'nyxian-browser/1.1.0 (WebKit on iOS)'; }
  async userAgent() {
    const page = await this.newPage();
    try { return await page.evaluate(() => navigator.userAgent); } finally { await page.close(); }
  }
  isConnected() { return this._connected; }
  async createBrowserContext() { return new Browser({ defaultViewport: this._defaultViewport }); }
  async createIncognitoBrowserContext() { return this.createBrowserContext(); }
  async close() {
    for (const page of this._pages) { page._closed = true; page._polling = false; }
    this._pages.clear();
    this._connected = false;
    await call('closeBrowser', { browser: this._id });
    this.emit('disconnected');
  }
  async disconnect() { return this.close(); }
}

async function launch(options) {
  await call('ping');
  return new Browser(options);
}

module.exports = { launch, devices, KnownDevices: devices, Browser, Page, ElementHandle, default: { launch, devices } };
"""#
}
