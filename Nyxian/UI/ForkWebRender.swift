/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-27 16:17 America/Mazatlan): a browser for Node scripts without Chromium (puppeteer can not
    run on iOS): hidden WKWebViews driven over a small HTTP server on 127.0.0.1 with a random token, used by
    the bundled npm module "nyxian-browser" (puppeteer-like: launch, newPage, goto, setContent, evaluate,
    screenshot, pdf, setViewport, close). Pages: open a URL or local file, or HTML from the script (relative
    images and CSS load from the script's folder); screenshots PNG or JPEG (whole page too); PDFs paged
    (A4, Letter, A3, A5, Legal or a size, margins, landscape) or one long page. Pages left open close after
    10 minutes without use. The server starts with Node's environment (ForkNode.environment) and passes
    NYXIAN_WEBRENDER (address) and NYXIAN_WEBRENDER_TOKEN. Needs proper testing.
*/

import Foundation
import UIKit
import WebKit
import Network

final class ForkWebRender: NSObject {
    static let shared = ForkWebRender()

    private(set) var port: UInt16 = 0
    let token = UUID().uuidString.replacingOccurrences(of: "-", with: "")
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "fork.webrender.server")
    private let startLock = NSLock()

    /// Pages by id (main thread only)
    private var pages: [String: ForkWebPage] = [:]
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

    private func run(_ c: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) {
        let op = c["op"] as? String ?? ""
        if op == "ping" { done(.success(["version": "1.0.0"])); return }
        if op == "newPage" {
            guard let host = hostView() else { done(.failure(Failure(message: "Nyxian has no window to hold the page (is it in the background?)"))); return }
            let page = ForkWebPage(owner: c["browser"] as? String ?? "", host: host,
                                   width: c["width"] as? Double ?? 800, height: c["height"] as? Double ?? 600)
            pages[page.id] = page
            done(.success(["page": page.id])); return
        }
        if op == "closeBrowser" {
            let owner = c["browser"] as? String ?? ""
            for (id, page) in pages where page.owner == owner { page.close(); pages[id] = nil }
            done(.success(nil)); return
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
        case "evaluate":
            page.evaluate(c["body"] as? String ?? "return null", arguments: c["args"] as? [Any] ?? [], done: done)
        case "setViewport":
            page.resize(width: c["width"] as? Double ?? 800, height: c["height"] as? Double ?? 600)
            done(.success(nil))
        case "setUserAgent":
            page.webView.customUserAgent = c["userAgent"] as? String
            done(.success(nil))
        case "screenshot":
            page.screenshot(fullPage: c["fullPage"] as? Bool ?? false, jpeg: (c["type"] as? String) == "jpeg",
                            quality: c["quality"] as? Double ?? 80, scale: c["scale"] as? Double ?? 2, done: done)
        case "pdf":
            page.pdf(c, done: done)
        default:
            done(.failure(Failure(message: "unknown command \(op)")))
        }
    }

    /// An invisible view in Nyxian's window: WebKit only draws views that are in a window
    private var holder: UIView?
    private func hostView() -> UIView? {
        if let holder, holder.window != nil { return holder }
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first
        guard let window else { return nil }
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

    /// The npm module "nyxian-browser" (tools/fork/node-browser/index.js), written next to the npm packages that
    /// come with Nyxian so require() and import() both find it
    func installModule(in modules: URL) {
        let folder = modules.appendingPathComponent("nyxian-browser")
        let index = folder.appendingPathComponent("index.js")
        if let current = try? String(contentsOf: index, encoding: .utf8), current == Self.moduleSource { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let package = #"{"name":"nyxian-browser","version":"1.0.0","main":"index.js","license":"MIT"}"#
        try? Data(package.utf8).write(to: folder.appendingPathComponent("package.json"))
        try? Data(Self.moduleSource.utf8).write(to: index)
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

/// One page: a WKWebView kept in the holder view
final class ForkWebPage: NSObject, WKNavigationDelegate {
    let id = UUID().uuidString
    let owner: String
    let webView: WKWebView
    var lastUse = Date()
    private var navigationDone: ((Result<Any?, Error>) -> Void)?
    private var navigationTimer: Timer?
    private var temporaryFile: URL?

    init(owner: String, host: UIView, width: Double, height: Double) {
        self.owner = owner
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.suppressesIncrementalRendering = false
        configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: max(width, 1), height: max(height, 1)), configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        host.addSubview(webView)
    }

    func close() {
        finishNavigation(.failure(ForkWebRender.Failure(message: "the page was closed")))
        webView.stopLoading()
        webView.navigationDelegate = nil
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
            webView.load(URLRequest(url: url))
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

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // document.fonts.ready: text measured with its web fonts before screenshots and PDFs
        webView.callAsyncJavaScript("if (document.fonts) { await document.fonts.ready; } return [location.href, document.title];",
                                    arguments: [:], in: nil, in: .page) { [weak self] result in
            var info: [String: Any] = ["url": webView.url?.absoluteString ?? "", "title": webView.title ?? ""]
            if case .success(let value) = result, let pair = value as? [Any], pair.count == 2 {
                info["url"] = pair[0]; info["title"] = pair[1]
            }
            self?.finishNavigation(.success(info))
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishNavigation(.failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finishNavigation(.failure(error))
    }

    // MARK: Scripts

    /// body is the body of an async function; its arguments are named in args order as __args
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

    // MARK: Screenshots and PDFs

    func screenshot(fullPage: Bool, jpeg: Bool, quality: Double, scale: Double, done: @escaping (Result<Any?, Error>) -> Void) {
        let original = webView.frame
        let take = { [weak self] in
            guard let self else { return }
            let configuration = WKSnapshotConfiguration()
            configuration.afterScreenUpdates = true
            let width = self.webView.bounds.width
            configuration.snapshotWidth = NSNumber(value: Double(width) * max(min(scale, 4), 0.25) / Double(UIScreen.main.scale))
            self.webView.takeSnapshot(with: configuration) { image, error in
                self.webView.frame = original
                guard let image else { done(.failure(error ?? ForkWebRender.Failure(message: "no screenshot"))); return }
                let data = jpeg ? image.jpegData(compressionQuality: max(min(quality, 100), 1) / 100) : image.pngData()
                guard let data else { done(.failure(ForkWebRender.Failure(message: "could not encode the image"))); return }
                done(.success(["data": data.base64EncodedString(), "width": image.size.width * image.scale, "height": image.size.height * image.scale]))
            }
        }
        guard fullPage else { take(); return }
        webView.evaluateJavaScript("Math.max(document.documentElement.scrollHeight, document.body ? document.body.scrollHeight : 0)") { [weak self] value, _ in
            guard let self else { return }
            let height = min(max((value as? Double) ?? Double(original.height), Double(original.height)), 16000)
            self.webView.frame = CGRect(x: 0, y: 0, width: original.width, height: CGFloat(height))
            // let WebKit lay out and draw the taller page before the snapshot (needs proper testing)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { take() }
        }
    }

    private static let paperSizes: [String: CGSize] = [
        "a3": CGSize(width: 841.89, height: 1190.55), "a4": CGSize(width: 595.28, height: 841.89),
        "a5": CGSize(width: 419.53, height: 595.28), "letter": CGSize(width: 612, height: 792),
        "legal": CGSize(width: 612, height: 1008), "tabloid": CGSize(width: 792, height: 1224),
    ]

    /// CSS lengths to PDF points: px (96 per inch), in, cm, mm, pt; plain numbers are px
    private static func points(_ value: Any?) -> CGFloat {
        if let number = value as? Double { return CGFloat(number * 0.75) }
        guard let text = (value as? String)?.lowercased().trimmingCharacters(in: .whitespaces), !text.isEmpty else { return 0 }
        let units: [(String, Double)] = [("px", 0.75), ("in", 72), ("cm", 72 / 2.54), ("mm", 72 / 25.4), ("pt", 1)]
        for (unit, factor) in units where text.hasSuffix(unit) {
            return CGFloat((Double(text.dropLast(unit.count).trimmingCharacters(in: .whitespaces)) ?? 0) * factor)
        }
        return CGFloat((Double(text) ?? 0) * 0.75)
    }

    func pdf(_ c: [String: Any], done: @escaping (Result<Any?, Error>) -> Void) {
        if c["singlePage"] as? Bool == true {
            let configuration = WKPDFConfiguration()
            webView.createPDF(configuration: configuration) { result in
                switch result {
                case .success(let data): done(.success(["data": data.base64EncodedString(), "pages": 1]))
                case .failure(let error): done(.failure(error))
                }
            }
            return
        }
        var paper = Self.paperSizes[(c["format"] as? String ?? "a4").lowercased()] ?? Self.paperSizes["a4"]!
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
            done(.failure(ForkWebRender.Failure(message: "the margins leave no room on the page"))); return
        }
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(webView.viewPrintFormatter(), startingAtPageAt: 0)
        renderer.setValue(NSValue(cgRect: paperRect), forKey: "paperRect")
        renderer.setValue(NSValue(cgRect: printable), forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, paperRect, nil)
        let count = max(renderer.numberOfPages, 1)
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: count))
        for index in 0..<count {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: index, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        done(.success(["data": (data as Data).base64EncodedString(), "pages": count]))
    }
}

extension ForkWebRender {
    static let moduleSource = #"""
// nyxian-browser 1.0.0 (fork doctoralvarez/Nyxian, 2026-12-27 16:17 America/Mazatlan)
// A puppeteer-like browser for Node scripts on iOS: pages are WKWebViews inside Nyxian (no Chromium).
//   const browser = await require('nyxian-browser').launch();
//   const page = await browser.newPage();
//   await page.goto('https://example.com');            // or a local file: page.goto('reporte.html')
//   await page.screenshot({ path: 'pagina.png', fullPage: true });
//   await page.pdf({ path: 'pagina.pdf', format: 'A4', margin: { top: '1cm', bottom: '1cm' } });
//   console.log(await page.evaluate(() => document.title));
//   await browser.close();
// Needs proper testing.
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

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

class Page {
  constructor(browser, id, viewport) {
    this._browser = browser;
    this._id = id;
    this._viewport = viewport;
    this._url = 'about:blank';
    this._timeout = 30000;
  }
  _call(op, fields) { return call(op, Object.assign({ page: this._id }, fields || {})); }
  setDefaultTimeout(ms) { this._timeout = ms; }
  setDefaultNavigationTimeout(ms) { this._timeout = ms; }

  async goto(target, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('goto', { url: toURL(target), timeout });
    this._url = info.url;
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async setContent(html, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('setContent', { html: String(html), cwd: (options && options.baseDir) || process.cwd(), timeout });
    this._url = info.url;
  }
  url() { return this._url; }
  async title() { return this.evaluate(() => document.title); }
  async content() { return this.evaluate(() => document.documentElement.outerHTML); }

  async evaluate(fn, ...args) {
    const script = functionBody(fn, args);
    return this._call('evaluate', { body: script.body, args: script.args });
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
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      if (await this.evaluate((sel) => !!document.querySelector(sel), selector)) return true;
      await sleep(100);
    }
    throw new Error('waitForSelector: ' + selector + ' did not appear in ' + timeout + ' ms');
  }
  async waitForFunction(fn, options, ...args) {
    const timeout = (options && options.timeout) || this._timeout;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const value = await this.evaluate(fn, ...args);
      if (value) return value;
      await sleep((options && options.polling) || 100);
    }
    throw new Error('waitForFunction timed out after ' + timeout + ' ms');
  }
  waitForTimeout(ms) { return sleep(ms); }
  async click(selector) {
    await this.evaluate((sel) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.click();
    }, selector);
  }
  async type(selector, text) {
    await this.evaluate((sel, value) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.focus();
      el.value = (el.value || '') + value;
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }, selector, String(text));
  }
  async setViewport(viewport) {
    this._viewport = Object.assign({}, this._viewport, viewport);
    await this._call('setViewport', { width: this._viewport.width, height: this._viewport.height });
  }
  viewport() { return this._viewport; }
  async setUserAgent(userAgent) { await this._call('setUserAgent', { userAgent }); }
  async addStyleTag(options) {
    const css = options.content || fs.readFileSync(options.path, 'utf8');
    await this.evaluate((text) => { const s = document.createElement('style'); s.textContent = text; document.head.appendChild(s); }, css);
  }
  async emulateMediaType(type) {
    // print styles: rules inside @media print are copied out so screenshots can use them too
    if (type !== 'print') return;
    await this.evaluate(() => {
      for (const sheet of Array.from(document.styleSheets)) {
        let rules; try { rules = sheet.cssRules; } catch (e) { continue; }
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
    const result = await this._call('screenshot', { fullPage: !!options.fullPage, type, quality: options.quality || 80, scale });
    return save(result, options);
  }
  async pdf(options) {
    options = options || {};
    const fields = {
      format: options.format || 'A4',
      landscape: !!options.landscape,
      margin: options.margin || {},
      singlePage: !!options.singlePage,
    };
    if (options.width) fields.width = options.width;
    if (options.height) fields.height = options.height;
    const result = await this._call('pdf', fields);
    return save(result, options);
  }
  async close() {
    await this._call('close');
    this._browser._pages.delete(this);
  }
  isClosed() { return !this._browser._pages.has(this); }
}

class Browser {
  constructor(options) {
    this._id = crypto.randomUUID();
    this._pages = new Set();
    this._defaultViewport = Object.assign({ width: 800, height: 600, deviceScaleFactor: 2 }, (options && options.defaultViewport) || {});
  }
  async newPage() {
    const v = this._defaultViewport;
    const result = await call('newPage', { browser: this._id, width: v.width, height: v.height });
    const page = new Page(this, result.page, Object.assign({}, v));
    this._pages.add(page);
    return page;
  }
  async pages() { return Array.from(this._pages); }
  async version() { return 'nyxian-browser/1.0.0 (WebKit on iOS)'; }
  async close() {
    this._pages.clear();
    await call('closeBrowser', { browser: this._id });
  }
}

async function launch(options) {
  await call('ping');
  return new Browser(options);
}

module.exports = { launch, Browser, Page, default: { launch } };
"""#
}
