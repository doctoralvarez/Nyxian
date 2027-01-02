# Fork doctoralvarez/Nyxian — Changelog

Fork version is tracked here and in each modified file's header.
The app's `VERSION` in `Config.xcconfig` is intentionally left untouched:
Nyxian uses it to check compatibility with emexLabs OTA updates.










## 2.42.0 — 2027-01-01 23:55 (America/Mazatlan)

- TestFlight: adding a person to an internal group ("Yo") that Apple refuses with 409 "Tester(s) cannot
  be assigned" no longer stops there. If that team user cannot see the app (a new app and the user is not
  set to All Apps), Nyxian gives it access to the app and adds it again; otherwise the message says which
  cause it is (not a team user or invitation not accepted, build still processing, limited role).

## 2.41.0 — 2026-12-31 19:32 (America/Mazatlan)

- Two uploads to App Store Connect at the same time: Subir a Connect on one app, back to Projects,
  Subir a Connect on another. Each upload is remembered on its own and every App Store Connect window
  lists them in "Uploads in Progress", each in its own row (which Mac, step, bar, and how it ended);
  a tap cancels it or opens GitHub. Last Upload / Refresh State / Cancel follow the window's own app
  (ForkAppStoreConnect 1.19.0, ForkAppStorePreflight 1.14.0). Needs proper testing.
- App Store (Xcode) 1.17.0: with two App Store runners on the Mac (appstore-mac and appstore-mac-2)
  each upload takes a free one. tools/fork/setup_appstore_runner.sh 1.1.0 installs the second one
  (`bash setup_appstore_runner.sh <TOKEN> 2`). Keep my runners alive 1.1.0, Ping mi Mac 1.3.0 and
  Apagar 1.3.0 know the new runner (appstore-mac-2).

## 2.40.0 — 2026-12-30 16:57 (America/Mazatlan)

- Import App from Zip: the "Imported" window has Export .ipa between Subir a Connect
  and OK; it opens the same Export .ipa window as hold a project › Export .ipa.

## 2.39.1 — 2026-12-29 20:35 (America/Mazatlan)

- Projects list: the version is read first from the file named like the app,
  then from the file whose code starts with @main (EZStats showed 2.26.0
  instead of 2.29.4, Extensionizer 1.1.1 instead of 1.5.1).

## 2.39.0 — 2026-12-29 19:55 (America/Mazatlan)

- Upload to App Store Connect sends the app's name with the upload: the run on
  GitHub is named "App Store (Xcode) <request> · <app>", Recent Uploads shows
  the name, and My Henge compares each upload's time with that app's previous
  one.

## 2.38.1 — 2026-12-29 19:40 (America/Mazatlan)

- Playgrounds Sync no longer puts back the old bundle ID: a project whose ID
  you set (Change Bundle ID… or the project's settings) keeps it, and an ID
  that only differs in capital letters is left alone (Apple counts it as the
  same ID).

## 2.38.0 — 2026-12-29 19:10 (America/Mazatlan)

- Projects list: each project shows its version right after its name (for
  example "Mi Manuscrito  1.73.4"), as it is inside the project now: the
  "Version:" in the header of its @main file, else its Bundle Short Version.
  Pull down to read them again.

## 2.37.0 — 2026-12-29 16:45 (America/Mazatlan)

- Settings › App Store Connect: at the bottom, "Recent Uploads" lists the last
  1 to 3 uploads sent to Xcode on Mac: the app, the result (Uploaded, Failed,
  Cut off, Cancelled, Running), the step it reached, when and how long it took.
  Tap one to open that run on GitHub.
- Builds on your Mac keep Node.js, Java, the test miniJVM and the Python venv
  there, and only download what changed.

## 2.36.1 — 2026-12-29 16:30 (America/Mazatlan)

- Settings › App Store Connect › Refresh State no longer closes Nyxian when
  the Mac's answer arrives (after a good upload, as with EZStats).

## 2.36.0 — 2026-12-29 10:55 (America/Mazatlan)

- Projects list: the title "Projects" uses its own row under the top buttons
  (large title), so it is no longer cut on an iPhone held upright.
- Project menu (hold a project) › "Change Bundle ID…", right after Export
  .ipa: a window shows the project's current bundle ID to edit; Save keeps
  the new one (Config/Project.plist), Cancel leaves the old one.

## 2.35.0 — 2026-12-28 19:55 (America/Mazatlan)

- The app icon's Assets.car is made on this device, no Mac and no actool:
  CoreUI's own writer (ForkCarWriter) draws the icon into a built-in actool
  template (same keys, sizes and opaque flag as actool, checked on the Mac
  with assetutil) and reads it back before keeping it. Set App Icon uses it
  first; the Mac only if it fails. Project menu › "Compile Icon on This
  Device" does it again from Config/AppIcon.png and shows the report.

## 2.34.0 — 2026-12-28 19:10 (America/Mazatlan)

- Projects list › sort button (two arrows, top right): Manual (the order you
  drag), Name A-Z / Z-A, Size largest / smallest first, Modified newest /
  oldest first. Size and date count every file inside the project; dragging a
  project switches back to Manual.

## 2.33.1 — 2026-12-28 18:10 (America/Mazatlan)

- "Check On-Device Icon Compiler" no longer crashes: it reads only CoreUI's
  own class names instead of walking every class in the app, and saves
  CoreUI-check.txt as it goes.

## 2.33.0 — 2026-12-28 15:30 (America/Mazatlan)

- Project menu › "Check On-Device Icon Compiler": lists the classes and
  methods of the iPad's CoreUI that write Assets.car (the ones actool uses on
  the Mac) and saves CoreUI-check.txt to share. First step to compile app
  icons on the iPad without the Mac.

## CI — 2026-12-28 13:10 (America/Mazatlan)

- Builds on your Mac survive losing the internet: the build runs detached
  (tools/fork/ci/offline_build.sh + nyxian_build.sh), finishes, keeps ccache
  and Xcode's cache, and leaves IPA, log and result in
  ~/Library/Caches/NyxianBuild/outbox. outbox-sync.yml (every 15 min on your
  Mac) uploads them and a report estado-<id>.json to the private backup as
  soon as the Mac is back online. A new job waits for a build still
  compiling in the same folder.

## 2.32.1 — 2026-12-28 12:40 (America/Mazatlan)

- Zip import: a folder with an @main App is the app even when its code
  mentions Safari / share / widget APIs (Extensionizer's zip said "No app
  was found").

## 2.32.0 — 2026-12-27 19:40 (America/Mazatlan)

- Assets.car (any compiled asset catalog) opens like a picture: tap it in the
  file list and Quick Look shows every image inside (app icon renditions
  too), one per swipe, read with Apple's CoreUI. Its row has its own icon.
- The project list shows the icon of a project whose only icon is an
  Assets.car.

## 2.31.4 — 2026-12-27 18:24 (America/Mazatlan)

- Set App Icon: the asset-catalog release is created on nyxian-sdk's default
  branch (it named a branch nyxian-sdk does not have: GitHub 422).
- Export: an embedded extension without NXExtensionPoint in its Project.plist
  gets it before building, so it links with `-e _NSExtensionMain` (a Safari
  extension failed with "undefined symbol: main").

## 2.31.3 — 2026-12-27 17:24 (America/Mazatlan)
- App icon: Set App Icon sends the icon to actool on your Mac first (iOS Asset Catalog workflow 1.2.0: a free
  runner "nyxian" or "henge", GitHub's Mac only if both are busy or the Mac is off). Your Mac keeps each result
  (~/Library/Caches/NyxianBuild/appicon), an icon already compiled is not sent again, Nyxian looks for the answer
  every 4 s, a failure on the Mac comes back with its reason, and the note names the Mac that compiled it
  (ForkAppStoreConnect.swift 1.17.0, ContentView.swift 1.66.1). Needs proper testing.
## 2.31.2 — 2026-12-27 16:53 (America/Mazatlan)
- Safari web extensions (com.apple.Safari.web-extension) as app extensions: NXBuilder 1.28.0 knows the point
  from the code (SFExtensionMessageKey) and gives it its principal class; the zip importer (ForkAppZipImport
  1.8.0) imports such a folder as an extension of the app, with its NSExtension and Resources (manifest.json,
  scripts, images). Needs proper testing.
## 2.31.1 — 2026-12-27 16:37 (America/Mazatlan)
- nyxian-browser 1.1.0 (ForkWebRender.swift 1.1.0), closer to puppeteer/Chromium: shared cookies per browser,
  page events (console, pageerror, dialog, load, framenavigated, popup, requestfailed), dialogs answered by the
  script, exposeFunction, evaluateOnNewDocument, goBack/goForward/reload, waitForNavigation, waitForNetworkIdle,
  element handles ($, $$, $x, click, type, boundingBox, element screenshot), keyboard, mouse, hover, focus,
  select, emulate(devices), extra headers, HTTP auth, JavaScript on/off, blockRequests (content rules),
  networkLog, metrics, PDF printBackground/header/footer/pageRanges, transparent screenshots. Needs proper testing.
## 2.31.0 — 2026-12-27 16:17 (America/Mazatlan)
- nyxian-browser: a puppeteer-like browser for Node scripts without Chromium. Pages are hidden WKWebViews inside
  Nyxian (ForkWebRender.swift 1.0.0), driven over 127.0.0.1 with a token: launch, newPage, goto (web or local file),
  setContent (relative images and CSS from the script's folder), evaluate, $eval, waitForSelector, click, type,
  setViewport, screenshot (PNG/JPEG, whole page) and pdf (A4/Letter/A3/A5/Legal or a size, margins, landscape,
  or one long page). Example tools/fork/node-examples/navegador.js. ContentView.swift 1.66.0. Needs proper testing.
## 2.30.4 — 2026-12-27 00:01 (America/Mazatlan)
- argon2 (and any native npm module that picks code by architecture): the Node headers' config.gypi says x64 (made
  on an Intel Mac), which won over arm64, so x86 SSE code (opt.c) was compiled. nyxian_gyp 1.5.0 uses a copy of it
  with target_arch/host_arch = arm64 (ContentView.swift 1.65.1). Needs proper testing.
## CI — 2026-12-26 23:43 (America/Mazatlan)
- One folder per project on your Mac for everything a build can reuse, shared by all its runners (nyxian, henge
  or a new one): ~/Library/Caches/NyxianBuild/<project>/ccache (+ work/ for kept sources). tools/fork/ci/mac_cache.sh
  1.0.0; node22-ios.yml 0.8.0 (also keeps the Node sources and build folder: build_node22_ios.sh 0.9.0, with a lock);
  ios-wheels.yml 1.14.0 (R packages and the C/C++ libraries through ccache); node-addons.yml 1.1.0; build.yml 1.4.0
  (wasm ccache, Xcode's compilation cache path shared, disk cleanup trims these folders). Paths under each runner's
  _work folder are relative for ccache, so one runner's objects are hits for the other. Your Mac no longer uploads
  ccache to GitHub's cache (GitHub's Macs still do). Needs proper testing.
## 2.30.3 — 2026-12-26 23:23 (America/Mazatlan)
- Node 22 now built with full ICU (node22-ios-22.9.0-728c1b6.zip): Intl works in every language (dates, numbers,
  collation, Unicode property escapes like \p{Lu}), so prettier and other tools that need it now run.
  Needs proper testing.
## CI — 2026-12-26 20:31 (America/Mazatlan)
- Live progress for builds on your Mac (build, ios-wheels, node22-ios, node-addons): tools/fork/ci/live.sh reads the
  runner's live log every minute and publishes live-<workflow>.txt on nyxian-sdk's "live" release (step, elapsed,
  last lines, % and time left against the last run of the same workflow). Needs proper testing.
## 2.30.2 — 2026-12-26 17:33 (America/Mazatlan)
- npm native modules: binding.gyp's `node -p "/regex/.test(process.env...)"` (argon2) is answered by nyxian_gyp
  itself; the node it started for that hung on the iPad (now stops after 20 s).
- rootfs/node_modules links to the bundled npm packages: import() and `import x from` find them (vega needs
  import(): it has top-level await). Needs proper testing.
## 2.30.1 — 2026-12-26 14:34 (America/Mazatlan)
- sharp 0.35.6 comes with Nyxian, with its iOS native module (node-addons.yml builds it on your Mac over the
  iOS libvips 8.18.8; glib, cairo, pixman, lcms2, expat now build for iOS too). Bundled .node files are signed.
- Fonts for canvas: FONTCONFIG_FILE with the iPad's fonts plus ~/fonts (copy .ttf/.otf/.ttc there from Files);
  canvas' registerFont() loads a font file from anywhere.
- canvas 3.2.5 comes with Nyxian, with its iOS native module (pango, fontconfig and cairo with fonts now build for
  iOS); registerFont() goes through fontconfig.
  Needs proper testing.
## 2.30.0 — 2026-12-26 12:47 (America/Mazatlan)
- npm packages come with Nyxian: simple-statistics, jstat, arquero, papaparse, exceljs, citation-js (DOI, CSL
  with Vancouver), docx, pdf-lib, pdfjs-dist, markdown-it, dicom-parser, dcmjs, jimp, vega, vega-lite, sql.js,
  typescript, prettier, esbuild-wasm (node-packages.yml installs them on GitHub's Linux machines). require()
  finds them anywhere; tsc and prettier work as commands. Examples in tools/fork/node-examples.
- node launcher 1.2.0: --experimental-require-module (require() of ES-module-only packages such as vega 6,
  arquero 8, pdfjs-dist), its warning hidden by the preload (1.4.0); TypeScript 5 (7 is native Go). Needs proper testing.
## 2.29.7 — 2026-12-26 12:36 (America/Mazatlan)
- npm native modules: the node started for binding.gyp runs in the shell's process group (it could be
  stopped by the terminal: npm i argon2 hung), stops after 60 s and says what it runs. Needs proper testing.
## 2.29.6 — 2026-12-26 11:50 (America/Mazatlan)
- npm native modules: `<!(node -p ...)` in binding.gyp that nyxian_gyp cannot answer runs real node
  (through Nyxian's posix_spawn); `-Werror` is dropped. argon2 builds (tested off device). Needs proper testing.
## 2.29.5 — 2026-12-25 23:15 (America/Mazatlan)
- Shell: npm/node-gyp use Nyxian's own nyxian_gyp, not an old copy in the folder the shell opened in
  (bcrypt kept linking with ' dynamic_lookup').
- R: `R CMD SHLIB` with no sources (a check) is quiet (rstan printed "no source files"). Needs proper testing.
## 2.29.4 — 2026-12-25 21:52 (America/Mazatlan)
- npm native modules: node-gyp's `'-undefined dynamic_lookup'` (one string) is split; bcrypt links again.
- R: `Rcpp::cppFunction`/`sourceCpp` find Rcpp.h (flags `-I"dir"` lose their quotes); a SHLIB that
  works is no longer taken as "no compiler"; `R CMD config CXX17` answered (rstan); inline's
  `.err.txt` written (rstan `stan_model` no longer breaks `sink`). Needs proper testing.
## 2.29.3 — 2026-12-25 20:50 (America/Mazatlan)

- WebAssembly in Node.js without JIT: the wasm3 interpreter (MIT, tools/fork/wasm/wasm3) as a
  Node-API module, lib/nyxian/nyxian_wasm.node, and the WebAssembly object over it (Module,
  Instance, Memory with grow, Table, Global, instantiate, instantiateStreaming…), installed by
  the preload (1.3.0). Slower than V8's JIT, but packages that ship .wasm load. Tried with jitless
  Node on Linux: imports, exports, memory and its growth, i64 as BigInt, f64, errors from imports.
  NYXIAN_NO_WASM=1 leaves it out. Needs proper testing.

## 2.29.2 — 2026-12-25 20:38 (America/Mazatlan)

- Native Node.js modules build by themselves on `npm install` (first one tried on the iPad: bcrypt,
  `hashSync` works). nyxian_gyp 1.2.0: npm's gyp loads binding.gyp (2.29.1: "name 'depth' is not
  defined"), settings come from the Release configuration, `process.versions.node` is answered and
  the module links with `-Wl,-undefined,dynamic_lookup`.
- `clang` in the shell keeps the values of `-undefined`, `-rpath`, `-e`, `-u` and other linker
  options (it took `dynamic_lookup` for a file).
- R compiles C/C++ with Nyxian's clang: `R CMD SHLIB` runs here (Rprofile.site 0.3.0, nyxian_r
  0.3.0), so rstan/brms can compile your own models (`stan_model`, `stan`, `brm`), as can
  `Rcpp::sourceCpp`/`cppFunction` and inline. pkgbuild's build-tools checks answer yes. Needs proper
  testing.
- tools/fork/jit/jittest.c 1.1.0: JIT on iOS 26 with TXM works from a process started in the shell
  (StikDebug + universal.js: "JIT OK: 42"). Step 1 of Node with JIT.

## 2.29.1 — 2026-12-24 17:20 (America/Mazatlan)

- Nyxian Shell has `printf` (it was missing, so `printf '…' > h.c` made no file) and `echo -e`.
- `clang` reports an input file that does not exist, and a run with nothing to compile is an error
  (2.29.0 ended "well" having done nothing, so `&& ./h` ran a program that was not there).
- Python downloads (urllib and friends) verify HTTPS with pip's certificates (SSL_CERT_FILE):
  they failed with CERTIFICATE_VERIFY_FAILED.
- Node: the `--experimental-strip-types` warning is really gone (preload 1.2.0).
- Programs linked by `clang` get python3's kind of signature and entitlements, so they start
  (2.29.0: "could not start (Input/output error)").

## 2.29.0 — 2026-12-24 16:38 (America/Mazatlan)

- C, C++ and Objective-C in Nyxian Shell: `clang`, `cc`, `gcc`, `c++`, `clang++`, `g++`. The shell
  hands the arguments to Nyxian, which compiles with CoreCompiler (the compiler it builds apps with,
  default target arm64-apple-ios16.0 and Nyxian's iOS SDK) and signs programs, .dylib and .node files
  it links, so they run or load. Example: `clang hola.c -o hola && ./hola`.
- Native Node.js modules: `node-gyp rebuild` (or `node-gyp all` for every package in node_modules)
  reads binding.gyp with npm's own gyp and compiles it with that clang into build/Release/*.node.
  `npm install` now skips install scripts (they start processes, which iOS does not allow) and then
  compiles the packages with a binding.gyp. Node's headers come inside the IPA (node/include/node,
  from the new "Node.js headers" workflow). gyp actions/rules are skipped for now.
- Needs proper testing (first tests: bcrypt, better-sqlite3).

## 2.28.4 — 2026-12-24 15:40 (America/Mazatlan)

- Every R package built for iOS (the ios-r-packages release, 300+) now comes inside
  the IPA, in R's own library: `library(ggplot2)` works without `install.packages()`
  or internet. They are signed with Python after an update. Downloads are kept on
  the Mac, so each build fetches only new or changed packages. The IPA grows by
  about 365 MB. Needs proper testing.
- Node: `--experimental-strip-types` no longer prints Node's "experimental"
  warning (.ts already goes through TypeScript here).

## 2.28.3 — 2026-12-24 14:12 (America/Mazatlan)

- TypeScript without JIT, for real this time: 2.28.2 still came out without
  typescript.js (the download from npm's registry failed on the Mac that
  built it). TypeScript 6.0.3 (Apache-2.0) now lives in this repository
  (tools/fork/vendor) and goes into Node's runtime with no download.
  Needs proper testing.

## 2.28.2 — 2026-12-24 13:43 (America/Mazatlan)

- TypeScript without JIT really included: 2.28.1 came out without
  typescript.js (the build fetched it with npm, which the Mac that built it
  lacks), so `node file.ts` still failed. Now fetched with curl from npm's
  registry. On the iPad 2.28.1 already showed: no expose_wasm warning, fetch
  and fetch from ES modules working. Needs proper testing.

## 2.28.1 — 2026-12-24 11:52 (America/Mazatlan)

- Node.js 22 without JIT, after testing on the iPad (npm, require, node --test,
  --env-file and servers worked; three things needed WebAssembly):
  - **fetch()** works again: it goes over node:http / node:https (redirects,
    gzip/br/deflate, AbortSignal) and answers with the real Response. Before,
    just touching fetch or Response ended the process (undici's HTTP parser
    llhttp is WebAssembly).
  - **TypeScript**: `node file.ts` (with or without --experimental-strip-types)
    runs with TypeScript's transpileModule instead of amaro (WebAssembly).
  - No more "Warning: disabling flag --expose_wasm" on every command.
  - Still missing without JIT: WebSocket (built-in) and WebAssembly itself
    (`npm i ws` gives a WebSocket client meanwhile).
  node launcher 1.1.0 and node_nojit_preload.js 1.0.0. Needs proper testing.

## 2.28.0 — 2026-12-24 09:04 (America/Mazatlan)

- **Node.js 22.9.0** in Nyxian (was 18.20.4), still without JIT: `node`,
  `npm` (10.x) and `corepack` in Nyxian Shell, built for iOS from
  nodejs-mobile's Node 22 branch (node22-ios.yml) and taken from the
  node-ios backup release; Node 18 stays as the fallback if it cannot be
  downloaded. Same folder layout as before, so Nyxian unpacks and signs it
  the same way. WebAssembly stays off (it needs JIT). Needs proper testing.
- Builds by hand (Run workflow) can say **which Mac**: auto, own-mac or github;
  your Mac and GitHub's can build the app (or R packages) at the same time.

## 2.27.0 — 2026-12-23 13:14 (America/Mazatlan)

- **Copy the text of a terminal window** without screenshots (Shell, Python
  and R consoles, any terminal window — Terminal.swift 1.13.0):
  - **Copy All** copies everything the window has shown, scrollback
    included: key bar's ⧉ key (next to paste), or right click (mouse) /
    two-finger click (trackpad) on the window › Copy All.
  - **Select Text…** opens the window's text as ordinary text, where a
    mouse, trackpad or finger selects any part (drag, double click, ⌘A,
    ⌘C), with Copy Selection, Copy All and Select All buttons: key bar's
    I-beam key, or the same right-click menu (which also has Paste).

## 2.26.2 — 2026-12-21 08:35 (America/Mazatlan)

- **Subir a Connect**: the App Store Connect window now scrolls all the way
  down (Refresh State and Cancel This Upload in view).
- While an upload is still in **Preflight**: Refresh State shows what it is
  doing (it said "Cancelled"), and Cancel This Upload stops it before anything
  reaches GitHub.
- "…is already being uploaded" now offers **Show Its Progress** and **Cancel
  Current Job and Start a New One**, also while it is in Preflight (before, only
  Close). A cancelled or replaced Preflight never sends anything.

## 2.26.1 — 2026-12-20 23:04 (America/Mazatlan)

- **Changing cameras inside Nyxian closed the app** (ForkCamParts 1.0.1):
  AVFoundation sets up the new camera by itself and needs its real lock, which
  Nyxian was answering for it. A camera that cannot be set up is now an error
  for the app (ForkCamHost 1.1.1).

## 2.26.0 — 2026-12-20 21:42 (America/Mazatlan)

- **The rest of the camera inside Nyxian** (ForkCamHost 1.1.0, ForkCamGuest
  1.1.0, ForkCamParts 1.0.0): photos with flash (JPEG and HEIC), QR and bar
  codes, zoom, tap to focus, exposure, torch, and the lens the app picks
  (ultra wide, telephoto...), also with its preview layer's points.
- Not covered: Live Photos, RAW, depth, faces, several cameras at once, frame
  rates set on the device, AudioQueue and audio units used directly.

## 2.25.0 — 2026-12-20 21:18 (America/Mazatlan)

- **Camera and video with sound for the apps that run inside Nyxian**
  (ForkCamHost, ForkCamGuest 1.0.0): Nyxian captures and hands the app the
  frames and the sound. A session with a microphone uses it at once; one
  without it runs as iOS runs it, and moves to Nyxian if iOS stops it. Works
  with the preview layer, the video and audio data outputs and the movie file
  output, front and back camera.
- **AirPods** (ForkMicHost 1.1.0, ForkMicGuest 1.1.0): they are the microphone
  when they are connected, also if they connect while recording, with iOS 26's
  high quality recording. An app that plays and records also plays on them.
- **Audio devices button** at the right of every app window's bar (NXWindowBar
  1.2.0): iOS's own list, to connect the AirPods without leaving the app.
- Not covered yet: photos (AVCapturePhotoOutput), zoom, focus and torch, code
  and face detection by the camera, AudioQueue and audio units used directly.

## 2.24.0 — 2026-12-20 20:38 (America/Mazatlan)

- **Microphone for the apps that run inside Nyxian** (ForkMicHost,
  ForkMicGuest 1.0.0): iOS lets the process that runs them ask for the
  microphone but not record. Now, when iOS refuses, Nyxian records and hands
  the sound to the app, which needs no change: AVAudioRecorder, and
  AVAudioEngine with a tap on its input node. The microphone is released when
  the app stops, closes or stops reading.
- Not covered yet: AudioQueue, audio units used directly, video with sound
  (AVCaptureSession), and an engine that sends the microphone on to other
  nodes.

## 2.23.0 — 2026-12-20 18:25 (America/Mazatlan)

- **Import App from Zip compiles C, C++ and Objective-C** (ForkAppZipImport
  1.7.0): those files and their headers went to Resources, where nothing is
  compiled ("undefined symbol" at the link). They now stay in their folders at
  the project's root, and the C / C++ / linker flags of the zip's
  Config/Project.plist are used with them (-lc++ is added for C++). Importing
  over a project that was imported wrong repairs it.
- **Microphone**: LiveProcess (the process that runs your apps inside Nyxian)
  declares NSMicrophoneUsageDescription too; until now only Nyxian itself did.

## 2.22.2 — 2026-12-20 18:15 (America/Mazatlan)

- **One upload per app at a time** (ForkAppStoreConnect 1.15.0): Subir a
  Connect, or the Xcode button, while that app is already being checked or
  sent no longer starts a second App Store (Xcode) run on GitHub (two taps
  sent two runs 10 s apart). It asks: Show Its Progress / Cancel It and Send
  Again / Close.
- App Store (Xcode) workflows: wait for GitHub's Xcode 27 Mac instead of
  moving to macos-latest (Xcode 26.6), and stop early with a clear message
  when the Mac's Xcode is older than the app's iOS target.


## 2.22.1 — 2026-12-20 17:40 (America/Mazatlan)

- **Subir a Connect** goes straight through Preflight → Xcode on Mac → App
  Store Connect for the chosen project; Preflight's findings are listed in
  Last Upload instead of a window (only an app that does not compile in
  Nyxian stops there).
- The App Store Connect window opened by Subir a Connect stays scrolled to
  its bottom (Last Upload, Refresh State, Cancel This Upload) on every change,
  until you scroll it yourself.

## 2.22.0 — 2026-12-20 17:10 (America/Mazatlan)

- **Version and build by themselves** for Xcode → App Store Connect (and Subir
  a Connect): Nyxian remembers each upload of each app (version, build,
  uploaded or why not). Before an upload the build moves past every build App
  Store Connect has for that version and every earlier upload; if Apple
  already approved that version, it moves to the next one (1.0 → 1.0.1).
- If Xcode still says the build was already used (ITMS-90189) or the version
  is closed (ITMS-90062 / 90186), the numbers are fixed and the upload is
  sent again once, by itself.
- Preflight shows the last upload and the last failed try.

## 2.21.1 — 2026-12-20 16:50 (America/Mazatlan)

- Import App from Zip: when the zip's projects already exist they are replaced
  right away, with no Import or Replace questions; only the result shows, with
  OK and Subir a Connect. A zip of new projects still asks first.

## 2.21.0 — 2026-12-20 15:55 (America/Mazatlan)

From Claude's zip to App Store Connect in fewer taps (from the screen
recording of the workflow):
- The **Import App from Zip** button is a menu: **Importar <newest zip>** of a
  zips folder chosen once (subfolders too), **Choose Zip…** (now opens in the
  folder of the last zip), and the folder setting.
- After an import, the alert has **Subir a Connect** for the imported app.
- **Subir a Connect** goes straight to Xcode on Mac when Preflight finds no
  errors; the Preflight window only appears when something must be fixed,
  and then its **Subir** button is at the top.
- Preflight's compile check waits for the compile on save that follows an
  import (up to 3 min) instead of skipping it.

## 2.20.0 — 2026-12-20 15:00 (America/Mazatlan)

- Projects list › hold a project › **Subir a Connect** (right after Export
  .ipa): Preflight, then Xcode → App Store Connect for that app, without going
  to Settings › App Store Connect and finding it in the list. The App Store
  Connect window opens on its own, so Last upload shows the progress.
- Build iOS App retries the private certificate download (a GitHub 504 had
  left 2.19.0 without its -cert.ipa).

## 2.19.0 — 2026-12-20 04:20 (America/Mazatlan)

- **Debug and Release like Xcode** (Settings › Toolchain › Speed › Run Builds
  / Export Builds (.ipa)):
  - Debug: Swift `-Onone -DDEBUG`, C/ObjC `-O0 -DDEBUG=1` (so `#if DEBUG`
    works as in Xcode). Default for both, as before plus the DEBUG define.
  - Release: Swift `-O` whole module, C/ObjC `-Os -DNS_BLOCK_ASSERTIONS=1`,
    linker `-dead_strip`: faster, smaller app, longer build.
  - Export's extensions use Export's configuration; Run, Compile on Save and
    Preflight use Run's. Changing a configuration compiles again once.

## 2.18.0 — 2026-12-17 21:10 (America/Mazatlan)

- Settings › App Store Connect › **TestFlight** (top right): your apps › their
  TestFlight groups › the testers of each. **+** adds a person (internal
  groups list your team's users; external ones take any e-mail), swipe takes
  them out, a group's public link copies with a tap.
- **Testers of all my apps**: a person added there goes into the internal
  group "Yo" (automatic distribution) of every app now, and of every app that
  Xcode on Mac uploads later.

## 2.17.1 — 2026-12-17 19:40 (America/Mazatlan)

- Last upload › Refresh State on an upload sent more than 75 minutes earlier
  said "No answer from the Mac in 75 minutes" without checking, even when the
  Mac had already answered. It now always reads the answer once first.

## 2.17.0 — 2026-12-17 18:55 (America/Mazatlan)

- **Second runner on your Mac, only for App Store uploads** (label
  `appstore-mac`, installed once with `tools/fork/setup_appstore_runner.sh`).
  An upload no longer waits for a Nyxian build: both run at the same time.
  Order for an upload: that runner when free → your Mac's main runner when
  free → GitHub's Mac. With your Mac off, a Nyxian build on GitHub's Xcode 27
  Mac and an upload run at the same time (the upload takes GitHub's standard
  Mac when Xcode 27's is busy).
- **Archive cache on your Mac**: per app, the project at a fixed path and its
  own DerivedData, so the next version only recompiles what changed (trimmed
  to 12 GB). DerivedData left by earlier uploads (one per upload, never
  reused) is removed. Apple's WWDR certificates are downloaded once.
- **Preflight compiles the app in Nyxian first** (Xcode on Mac): errors in the
  code show on the iPad with their file before anything goes to the Mac.
- **Set App Icon…** compiles the icon into Assets.car on a Mac by itself, in
  the background; the next .ipa carries it.
- Included since 2.16.1 (commits from 2026-12-16/17): Cancel This Upload,
  Refresh State keeps the last progress, the Distribution certificate is kept
  and reused, WWDR intermediates in the upload keychain, your Mac only when
  it is free.

## 2.16.1 — 2026-12-15 21:04 (America/Mazatlan)

- App Store Connect › Last upload no longer says "No upload yet" after you
  close Nyxian or install another version while an app is still in Xcode or
  on its way to App Store Connect. The upload sent to Xcode is remembered
  until its answer is read: opening the screen follows it again, and
  **Refresh State** shows how it is going now (which Mac, step, percentage)
  or how it ended (failed, uploaded, Apple's VALID / INVALID / PROCESSING).

## 2.16.0 — 2026-12-15 20:39 (America/Mazatlan)

- Settings › App Store Connect › **Last upload** follows Xcode while it works
  (Xcode on Mac):
  - which Mac builds: 🖥 your Mac with its name (self-hosted) or ☁️ GitHub's
    Mac — already while it waits for it;
  - the step and target: getting the projects, Xcode project, compiling
    Swift / linking / signing per target, distribution signing, upload;
  - a bar with an approximate percentage and the minutes, every 15 s.
    During the archive the percentage counts the targets linked and
    estimates the current one by time (in Release Xcode does not say how
    many files are left); during the upload it is Xcode's own "Progress N%"
    when it prints it.
- The App Store (Xcode) workflow writes `<request>-status.json` on the
  private release for it (tools/fork/appstore/progress.py) and removes it
  at the end.

## 2.15.2 — 2026-12-09 18:47 (America/Mazatlan)

- Import App from Zip: a folder that is the app's copy for Xcode / GitHub
  (project.yml, .xcodeproj, .xcworkspace or .github — e.g.
  "DuplicaPantalla_GitHub" with App / Extension / Compartido) is left out
  when the Nyxian folders are next to it; it made a second app named "App".
  With "OAD_1.17.0 EO_1.6.0 MM_1.73.0 DP_1.3.0.zip": DuplicaPantalla +
  Emisor (Broadcast Upload), MiManuscrito + widget + Share, Échale ojo,
  Ojo al Detalle.

## 2.15.1 — 2026-12-09 18:36 (America/Mazatlan)

- Import App from Zip, zips of several apps:
  - an app folder with a generic name ("App", "Application", "Main",
    "Sources"…) takes the name of the zip or folder it came in, instead of
    making a project called "App"; an extension with a generic name
    ("Extension", "Widget", "Share"…) becomes <app><name>;
  - an extension that came as its own zip or folder next to several apps
    (Emisor.zip beside DuplicaPantalla.zip and others) goes to its app —
    by name, CFBundleDisplayName, App Group or shared Swift file names —
    instead of being left out;
  - two apps with the same name in one zip are pointed out in the summary.

## 2.15.0 — 2026-12-09 17:33 (America/Mazatlan)

- **Broadcast Upload extensions (ReplayKit)**, next to widgets and Share
  extensions:
  - Import App from Zip recognizes one by its Info-extra.plist
    (`com.apple.broadcast-services-upload`), or else by its code
    (`import ReplayKit` + `RPBroadcastSampleHandler`); before, it was taken
    for shared code or forced to be a widget.
  - New project › App › Interface **Broadcast Upload** (SampleHandler.swift
    and the Info-extra.plist block).
  - In the .ipa its `PlugIns/<Name>.appex/Info.plist` gets
    `CFBundlePackageType = XPC!` and NSExtension = point
    `com.apple.broadcast-services-upload`, principal class `SampleHandler`
    (or the `@objc` name of the class that inherits RPBroadcastSampleHandler)
    and `NSExtensionAttributes › RPBroadcastProcessMode =
    RPBroadcastProcessModeSampleBuffer`; no WidgetKit keys. An
    `RPBroadcastProcessMode` written next to the point is moved into
    NSExtensionAttributes.
  - It links with `-e _NSExtensionMain` and ReplayKit, VideoToolbox,
    CoreMedia, AVFoundation and Network.
- **Every extension**: the kind's template with the extension's
  Info-extra.plist NSExtension merged over it in depth — what you wrote wins
  (point and principal class are never overwritten). Without a point in
  Info-extra.plist, the kind comes from the code.
- **Export checks**: an extension that would go out as a widget without
  widget code (no WidgetBundle / Widget / ActivityConfiguration) stops the
  export with an error in the build log instead of an .ipa iOS ignores.
- Extensions are built and signed before the app's own signature.
- Export › Extensions shows each one's kind (Widget, Share, Broadcast
  Upload); ▶ opens the widget gallery only for widgets.
- App Store (Xcode on Mac): the same template for Broadcast Upload, and the
  extension's own point wins over the manifest's.

## 2.14.2 — 2026-12-06

- Import App from Zip › Replace kept only the zip's AppEntitlements.plist, so
  entitlements turned on in Export (Increased Memory Limit, Extended Virtual
  Addressing…) were lost on every re-import. The project's entitlements now
  stay; the zip's are added on top.

## 2.14.1 — 2026-12-06

- Swift in Batches failed at once ("The Swift compile step for … stopped
  without a message", Mi Manuscrito): when a job runs, its input files and
  output file are added to its arguments, and the batch job had them set, so
  every file and the first object file were given twice. A batch job now
  carries everything in its arguments only, like the driver's own Swift jobs.
- Safety net: a batch that still fails without an error in the code is
  compiled again file by file at once (the build goes on), what the
  compiler printed is shown in Issues, and batches stay off on this device
  until Settings › Toolchain › Swift in Batches is turned on again.

## 2.14.0 — 2026-12-06

Faster builds and exports (Settings › Toolchain › Speed):

- **Swift in batches** (on by default), as Xcode does: the Swift files to
  compile are split into one batch per thread, and each batch is a single
  compiler run with several primary files, instead of one run per file in
  which every other file of the project is read and checked again. Issues
  still show on their own file; incremental builds batch the changed files.
- **Export with nothing changed**: every file of the app and of its
  embedded extensions (size and date), the flags and this Nyxian's build are
  compared with those of the last good .ipa; only if all match is that .ipa
  handed over at once. Any change builds as usual.
- An embedded **widget / Share extension that did not change is not compiled
  again**: its last bundle is used, signed for the app as before.
- **The .ipa is written faster** (fastest deflate level: slightly bigger).
- **Compile on Save** (on by default; not in Low Power Mode or when the
  device is hot): a few seconds after you save a Swift file, what changed is
  compiled in the background, so Run / Export have less left to do; they
  wait for it and go on from there (one build of a project at a time).
- **Warn About Slow Code** (off by default): functions and expressions that
  take the compiler more than 300 ms become warnings in Issues.
- **Mis ipas**: every exported .ipa is also kept in Nyxian's folder ›
  "Mis ipas" (Files app) as "<App>_<version>.ipa", in case its share sheet
  was closed or never seen.

## 2.13.1 — 2026-12-01

- Import App from Zip: a zip of app zips ("PM_… MA_… MM_….zip") became one
  project. The folders made from the inner zips end in a version
  ("MiAnalisis_v2.17.2"), which looked like a file extension ("2"), so they
  were skipped as bundles. Only bundle-like folders (.xcassets, .xcodeproj,
  .lproj…) are skipped now: each inner zip is its own app project, with its
  widget and Share extension.

## 2.13.0 — 2026-12-01

- Import App from Zip: **several apps in one zip**. Zips inside the zip are
  opened too (two levels), and every app found — a zip or folder of its own,
  or app folders side by side — is imported with its own widget and Share
  extension (matched to the app whose name they start with). The summary
  groups the projects by app, Replace / Keep Both applies to each project
  that already exists, and an app that fails does not stop the others (the
  result says which one and why).

## 2.12.3 — 2026-12-01

- Import App from Zip: when the app's Swift files came inside one more folder
  (e.g. `EZStats/EZStats/*.swift`), the project got that folder with the
  Swift files in it. They now go to the project's root (the folder that
  wraps all of them is left out of the paths, also for resources), and a
  zipped Nyxian project's own Config folder is no longer copied as resources.

## 2.12.2 — 2026-11-30

- Import App from Zip: the version a zip or folder name carries is left out
  of the new project's name and bundle ID — "EZStats_v2.18.2" becomes
  "EZStats" (also "-1.0", " v3", "FocusPocusV3", " (1)", GitHub's "-main").

## 2.12.1 — 2026-11-30

- Import App from Zip: when a project with the same name already exists (the
  app, the widget or the Share extension), it asks first: **Replace** (that
  project gets the zip's files — its Swift files are replaced, resources with
  the same name overwritten, Info-extra.plist keys updated; its Config,
  bundle ID, name, icon and extensions stay), **Keep Both** (new projects, as
  before) or **Cancel**.

## 2.12.0 — 2026-11-30

- **Import App from Zip** (new button next to Import in Projects, and in
  Import's menu): a zip with an app's files becomes a Nyxian project with the
  usual Config and Resources folders. Swift files keep their folders,
  Info.plist becomes Info-extra.plist (without Xcode's `$(VARIABLES)` and the
  keys Nyxian writes), `.entitlements` becomes Config/AppEntitlements.plist,
  asset catalogs become loose images (and the app icon), everything else goes
  to Resources.
- When the zip holds several folders, the app, its widget extension and its
  Share extension are recognized (by their Info.plist, or @main App /
  WidgetBundle / the Share view controller, or the folder name) and each one
  becomes its own project; the widget and the Share extension are turned on
  in the app's Export › Extensions. A Share extension gets its point, its
  view controller as principal class and an activation rule (text, a link,
  images, files) when it lacks them. Folders of code without @main go into
  every project (Shared/<name>). A summary shows what was found before
  anything is created.

## 2.11.0 — 2026-11-29

- Share extensions (and other app extensions besides widgets) built with the
  app: an extension project can declare its own `NSExtension` in its
  Info-extra.plist (point `com.apple.share-services`, principal class,
  activation rule). Export embeds it with that point instead of the widget's,
  and App Store Connect › Xcode on Mac keeps it too. Turn the extension on
  in Export › Extensions (off and on again if it was on before).

## 2.10.3 — 2026-11-29

- Parallel .ipa exports: when the last one ended, the "Live checking and
  previews are back on" alert could close the save / share sheet of the
  .ipa before you could use it. That notice (and "…paused…") is now a line
  above the export rows in Projects, not an alert; "back on" goes after a
  few seconds.

## 2.10.2 — 2026-11-29

- **Linker fix**: projects with many files (more than 64 linker arguments,
  e.g. EZStats with 27 Swift files) failed with `ld64.lld: error: unknown
  argument '-enable-linkonceodr-outlining'` and `must specify -arch`, even
  though every Swift file compiled. CoreCompiler added `ld64.lld` to the
  argument storage after taking the pointers to the arguments; when the
  storage grew, the short arguments (`-mllvm`, `-arch`, `arm64`, ...) were
  left pointing to freed memory. `ld64.lld` now goes in first and the
  pointers are taken last (CCLinker.cpp 1.0.0).
- Protections in the linker: an LLVM option without its `-mllvm` gets one,
  `-arch arm64` is added if missing, and a failed link shows in Issues how
  many arguments it received (and the full command when one was not
  understood).

## 2.10.1 — 2026-11-29

- Build widget: when a build or .ipa failed (or ended any way), the small
  widget kept a clock counting up. It now shows the time it ended
  ("Ended 3:21"), and a build with a result always counts as ended, so no
  timer keeps running.

## 2.10.0 — 2026-11-29

- Up to **3 .ipa exports at once** from the projects list (hold a project ›
  Export .ipa › Export, then the same with another project). Each one is a
  row above the projects (name, stage, percentage, bar, Cancel); when it
  ends, Share (the share sheet opens by itself when nothing else is on
  screen) or Issues. A fourth waits in the queue, as does one whose project
  or embedded widget another export is building. Inside a project, Export
  is still the window's own build.
- While those exports run, live checking of the code, the App Preview
  (iPad) and live previews are paused (memory and cores go to the exports);
  the builds share the cores (fewer threads each).
- One Live Activity shows every export: the first on top and a line for
  each other (lock screen and expanded Dynamic Island; compact "42% +2");
  the Build widget lists them too (medium), "+2" in small / rectangular.
- The background task stays while any build runs; each build gets its own
  notification when you are away. Each build keeps its own Cancel, Build
  Times and "what was compiled" lists (they were global).

## 2.9.1 — 2026-11-29

- Builds left running outside Nyxian (Export .ipa, Run) paused, crawled or
  failed, while staying in Nyxian the same project built fast. Three causes:
  - SideStore re-signs Nyxian as `<id>.<TEAMID>`, so the background task's
    exact Info.plist entry no longer matched and none was asked for: iOS froze
    Nyxian about 30 s after you left. Info.plist also allows `<id>.*` and the
    build adds `<id>.<TEAMID>.build` (secret APPLE_TEAM_ID); the task is
    queued instead of dropped when iOS cannot start it at once.
  - iOS suspends the compile daemon (compilerd) while Nyxian is in the
    background: its jobs waited until you came back, or failed with
    "Couldn't keep connection with remote compilation service instance.".
    In the background the jobs now run inside Nyxian, and a job the daemon
    loses is run again inside Nyxian instead of failing the build.
  - The build ran at background QoS (the lowest; iOS throttles its CPU and
    disk outside the app): now user-initiated.

## 2.9.0 — 2026-11-28

- Build progress outside Nyxian, for Run, Export (.ipa) and Build:
  - **Live Activity** on the lock screen and in the Dynamic Island: project,
    Run / Export .ipa / Build, stage (Preparing, Compiling, Building widgets,
    Signing / Installing, Creating .ipa), percentage, time and a bar; at the
    end how it went, for 2 minutes. Settings › Toolchain › Build Live
    Activity turns it off.
  - **Nyxian Build widget** (new NyxianWidget extension, bundle ID
    `<Nyxian id>.BuildWidget`): home screen small / medium and lock screen
    circular / rectangular / inline; the build in progress, else the last
    builds (result, time, how long ago). It reads the App Group
    `group.org.emexlabs.nyxian.shared` (with SideStore's Team ID suffix when
    it adds one).
  - NXBuilder 1.19.0 reports each stage (ForkBuildLive); Info.plist has
    NSSupportsLiveActivities (+ FrequentUpdates).
  - The IPA signs the widget and Nyxian with the shared App Group
    (`tools/fork/sideload-app.entitlements`, `NyxianWidgetSupport/NyxianWidget.entitlements`
    in build.yml). Before, only Nyxian and LiveProcess got entitlements and
    without the group, so SideStore would not register it and the widget
    would see no builds.
  - ForkBuildLive.swift and ForkBuildShared.swift registered in the project
    (Nyxian target, kept out of SuperSlot), like the other fork files: the
    first 2.9.0 build failed with "cannot find 'ForkBuildLive' in scope".

## 2.8.9 — 2026-11-26

- App Store (Xcode): make_project.py 1.3.0 leaves out `UIRequiresFullScreen = NO`
  (the default; iOS 26 deprecates the key and Xcode warned in every target).

## 2.8.8 — 2026-11-26

- Closing an app within 15 s of Run (close button or switcher swipe) no longer
  shows "closed … s after starting: SIGKILL". The window session now says it
  was you before ending the app; the window lookup of 2.3.4 could miss it.
- Xcode on Mac (make_project.py 1.2.0): a folder inside Resources stays a
  folder in the app (Resources/Sub/data.json → Sub/data.json, as Nyxian's own
  build copies it; it was flattened), and Info-extra.plist is no longer copied
  into the app as a stray file.

## 2.8.7 — 2026-11-23

- TestFlight after Xcode on Mac: Apple answers 409 "Tester(s) cannot be
  assigned" while the app has no processed build yet. Nyxian now says so
  plainly and adds you to the internal group "Yo" again as soon as Apple
  marks the build VALID (ForkAppStoreConnect 1.5.1, ForkAppStorePreflight
  1.4.1).

## 2.8.6 — 2026-11-23

- App Store (Xcode) workflow 1.6.0: the export signs **manually**. A new
  script, `tools/fork/appstore/api_signing.rb`, creates for each upload an
  Apple Distribution certificate and an App Store profile per bundle ID
  through the App Store Connect API, puts them in a keychain of its own, and
  removes them at the end (already uploaded builds are not affected). Xcode's
  automatic signing with the key failed at export as well ("exportArchive
  Authentication failed" / "No profiles"), while the API itself creates
  certificates and profiles fine (checked with a self-test). Push builds get
  `aps-environment = production`.

## 2.8.5 — 2026-11-23

- App Store (Xcode) workflow 1.5.0: uploads archive **unsigned**, then sign the
  archive locally without a certificate (`codesign -s -`) with each target's
  entitlements, and the export signs for the App Store with the key. Archiving
  signed made Xcode create iOS App Development profiles with the API key,
  which Apple refuses ("Authentication failed … bearer token" + "No profiles …
  iOS App Development"), so every upload failed. The export does not need
  development profiles.

## 2.8.4 — 2026-11-23

- App Store (Xcode) workflow 1.4.0: self-test request IDs
  `selftest-sign-<TEAMID>-...` archive the widget probe signed with the App
  Store Connect key for that team, to tell a signing problem of one app from
  one of the whole account. (The key check also covers bundle IDs,
  certificates and profiles since 1.3.1.)

## 2.8.3 — 2026-11-23

- App Store (Xcode) workflow 1.3.0: before archiving it checks the App Store
  Connect key itself. It trims spaces and line breaks from `ASC_KEY_ID` and
  `ASC_ISSUER_ID`, rebuilds `ASC_KEY_P8` when it was pasted on one line (the
  GitHub app on iPhone does that), and asks App Store Connect whether the key
  works; when it does not, Last Upload says so plainly (HTTP code and Apple's
  reason) instead of Xcode's "Authentication failed".

## 2.8.2 — 2026-11-23

- Projects list › hold a project › **Export .ipa**: opens the same Export .ipa
  window as the box button inside the project (checks, version and build,
  extensions, Export), without opening the project first. "Export" (the
  project as a .zip) and "Export as Swift Playgrounds App" stay as they were.

## 2.8.1 — 2026-11-23

- Preflight: an app that asks for iCloud gets a ⓘ that copies its container's
  name (iCloud.<bundle id>) and opens developer.apple.com › Identifiers ›
  iCloud Containers, where + › iCloud Containers makes it (paste the name).
  Apple's API cannot create containers; Xcode on Mac assigns it to the App ID.

## 2.8.0 — 2026-11-23

- Export compliance everywhere: Settings › App Store Connect, Preflight and
  Xcode on Mac declare ITSAppUsesNonExemptEncryption = NO in Info-extra.plist
  of every app project that says nothing (a YES you wrote stays), so builds
  are not held in "Missing Compliance".
- TestFlight by itself: after Xcode on Mac uploads, Nyxian makes sure the app
  has the internal group "Yo" with automatic distribution and you (the
  Account Holder) in it. Each new build then reaches your TestFlight app by
  itself; a new app still sends one invitation e-mail to accept (Apple's rule).

## Tools — App Store (Xcode) workflow 1.2.0 (2026-11-23)

- Fixed "exportArchive: The archive contains nothing that can be signed":
  no Swift file was compiled, because the Xcode project's source paths started
  with "../" and the rule leaving hidden files out ("**/.*") matched "..". The
  Xcode project is now made inside the request folder (make_project.py 1.1.0),
  and the archive step stops with a plain error when the archive has no
  executable, instead of "ARCHIVE SUCCEEDED" on an empty app. No Nyxian
  update needed.

## 2.7.7 — 2026-11-23

- Xcode on Mac: Settings › App Store Connect scrolls down to Last Upload when
  it starts and follows it while it works, so you watch each step live.
  When Xcode answers, Last Upload says plainly how it went with Xcode's own
  lines: ✅ ** ARCHIVE SUCCEEDED ** (and the upload when it uploads), or ❌ the
  step where it stopped (** ARCHIVE FAILED ** …) and where its log is
  (Files › On My iPad › Nyxian › AppStoreConnect).

## 2.7.6 — 2026-11-22

- Xcode on Mac: the log in Files › Nyxian › AppStoreConnect is named after the
  app (Xcode-Fix AH-log.txt) instead of its project folder's ID.

## 2.7.5 — 2026-11-22

- Preflight's "No app … in App Store Connect" has a fix (ⓘ): Nyxian registers
  the bundle ID at Apple, copies it and opens App Store Connect › Apps, where
  + › New App lists it (SKU: paste). Apple's API cannot create the app record
  itself, so that one tap stays yours, once per app.

## 2.7.4 — 2026-11-22

- App Icon (Assets.car) failed with "GitHub 403 … Resource not accessible by
  personal access token": it put the icon on a release of the public fork,
  which needed "Contents: Read and write" there. The icon and Assets.car now
  go through the private repository, like Xcode on Mac, so one token with
  "Contents: Read and write" on nyxian-sdk and "Actions: Read and write" on
  Nyxian serves both, and the icon is never public.

## 2.7.3 — 2026-11-22

- Swift Playgrounds export and the Playgrounds sync take Preflight's fixes
  along, so an app without widgets can be uploaded from Swift Playgrounds
  with them. Info-extra.plist goes to the package's root and Package.swift
  points to it (`additionalInfoPlistContentFilePath`): its keys
  (ITSAppUsesNonExemptEncryption, background modes, URL schemes, purpose
  strings Package.swift cannot hold…) reach the app's Info.plist; what
  Package.swift sets itself (orientations, launch screen, identity, purpose
  strings it already has as capabilities) stays out of it.
  PrivacyInfo.xcprivacy goes in as a resource of the app target, as Apple
  asks for packages. Importing such a package keeps Info-extra.plist at the
  project's root. Version and build already went over.

## 2.7.2 — 2026-11-22

- Increased Memory Limit and Extended Virtual Addressing (Export ›
  Capabilities, per app or widget) now go to the App Store too: Xcode on Mac's
  automatic signing turns them on for exactly those App IDs. Apple's App Store
  Connect API refuses these two, so Nyxian does not pretend: Preflight says so,
  and the .ipa upload says when a profile lacks them (turn them on once at
  developer.apple.com or with GetMoreRam).

## 2.7.1 — 2026-11-22

- iCloud and Push Notifications through your Apple Developer account, only
  for the apps and widgets that ask for them. Export › Capabilities has Push
  Notifications now (aps-environment), next to iCloud and App Groups, in each
  project (a widget in its own). Settings › App Store Connect then turns on
  ICLOUD / PUSH_NOTIFICATIONS (and App Groups) for exactly those bundle IDs at
  Apple: before Xcode on Mac signs, and before the .ipa upload makes its App
  Store profiles (there it reads what each bundle's signature asks for).
  A widget's iCloud uses its app's container. The API cannot create iCloud
  containers: Nyxian says which one to create and assign once at
  developer.apple.com. Preflight lists, per app and widget, what it asks for
  and whether its App ID already has it.

## 2.7.0 — 2026-11-22

- Settings › App Store Connect › **Xcode on Mac (recommended)**: tap an app,
  Preflight checks it, then its project and the widgets its Export embeds go
  to Apple's Xcode on your Mac (GitHub's when yours is off or asleep), which
  builds, signs (automatic, your API key) and uploads it to App Store
  Connect; Nyxian follows the build until Apple says it is ready. The build is
  Xcode's own: DTXcode, DTSDKBuild, Assets.car, Metadata.appintents and the
  privacy report are real, nothing written in their place. "Xcode Check"
  only archives, without signing or uploading. The projects, the log and the
  result only go through the private repository; the log ends up in
  Files › Nyxian › AppStoreConnect. One-time setup: the repository secrets
  ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (and APPLE_TEAM_ID, or Team ID here),
  and "Contents: Read and write" on the private repository for the token.
- **Preflight**, before a build number is spent, for a project and for an
  .ipa: what Apple would answer, with its ITMS code. It fixes in the project
  what it can: PrivacyInfo.xcprivacy with the required-reason APIs the code
  uses (ITMS-91053), the four iPad orientations (ITMS-90474) and an empty
  UILaunchScreen (ITMS-90475) in Info-extra.plist, ITSAppUsesNonExemptEncryption
  = NO after you confirm, and a build number above App Store Connect's last
  one (ITMS-90189). It also checks the app record, the icon (1024×1024, no
  alpha), purpose strings (ITMS-90683), widgets, and in an .ipa the SDK
  (ITMS-90725), architectures (ITMS-90087), private frameworks (ITMS-90338)
  and versions of the extensions (ITMS-90473).
- An .ipa exported by Nyxian gets no DTXcode / DTXcodeBuild / DTSDKBuild:
  they would claim an Xcode that did not build it. Its Preflight says
  ITMS-90534 and points to Xcode on Mac.

## Tools — App Store (Xcode) workflow

- `.github/workflows/appstore-xcode.yml` and `tools/fork/appstore/make_project.py`:
  the last step to the App Store done by Apple's Xcode on a Mac (yours when
  online, GitHub's otherwise). Nyxian's projects (the app and the extensions
  its Export embeds) become an Xcode project (XcodeGen); xcodebuild archives,
  signs (automatic, your API key) and uploads it. The project, the log and the
  result only go through the private repository.

## 2.6.0 — 2026-11-22

- App Store signing for apps with widgets. Settings › App Store Connect signs
  the app and each extension with its own App Store profile, and now writes
  what the App Store checks and LiveContainer's zsign left out: each bundle's
  embedded.mobileprovision and its _CodeSignature/CodeResources
  (ZSigner signAppStore).
- Automatic signing with the API key: the bundle IDs of the app and of each
  extension are registered, App Groups turned on, and one App Store profile
  is made per bundle ID with your distribution certificate, at every upload.
  Create Distribution Certificate makes one from an RSA key generated on the
  device (CSR to App Store Connect, the answer packed as .p12 in the
  Keychain). App Groups themselves are created once at developer.apple.com;
  Nyxian says which profile lacks one.
- App Icon (Assets.car): the App Store wants the icon in an asset catalog,
  which only Apple's actool writes. Nyxian sends the project's
  Config/AppIcon.png to the new "iOS Asset Catalog" workflow
  (ios-assets.yml, on a Mac), keeps the answer in Config/AssetCatalog, and
  Export puts Assets.car, the AppIcon PNGs and CFBundleIconName in the app.
  The GitHub token needs "Contents: Read and write" too.

## 2.5.0 — 2026-11-22

- Settings › App Store Connect: upload your apps to App Store Connect from
  the device, with your own Apple Developer account.
  - API Key: Issuer ID, Key ID and the AuthKey_<Key ID>.p8 from App Store
    Connect › Users and Access › Integrations (role App Manager or Admin).
    Requests are signed with an ES256 JWT (CryptoKit); Test Connection lists
    your apps. The key stays in the Keychain.
  - Distribution Signing: your Apple Distribution certificate (.p12 and its
    password, in the Keychain) and App Store provisioning profiles. An .ipa is
    re-signed for the App Store with zsign (entitlements from the profile, no
    get-task-allow). Apps with extensions (widgets) are not signed here yet:
    each extension needs its own profile.
  - Upload: Apple's Build Uploads API (`buildUploads`, `buildUploadFiles`, the
    parts to Apple's presigned URLs, commit), then the build upload's state
    with Apple's errors and warnings, followed every 20 s.

## 2.4.0 — 2026-11-22

- App Intents work in exported apps and their widgets. Export writes
  `Metadata.appintents` (`extract.actionsdata` + `version.json`) into the app
  and into each embedded extension, the index Xcode's
  appintentsmetadataprocessor writes and iOS needs to run an intent. Without
  it a widget's `Button(intent:)` or a Live Activity's button showed but did
  nothing. Nyxian reads the intents from the project's Swift sources:
  top-level structs adopting `AppIntent`, `LiveActivityIntent` (runs in the
  app's process) or `AudioRecordingIntent`, with a plain string `title` and
  no `@Parameter` (make one intent per action). The Issue Navigator lists the
  intents indexed and any left out, and warns when a name is not found in
  the binary.

## 2.3.4 — 2026-11-22

- Closing an app within 15 s of Run (switcher, its close button, Stop) no
  longer shows "closed … s after starting: it stopped with SIGKILL". When the
  app had shown its window, SIGKILL/SIGTERM means you closed it. Crashes and
  apps that never show a window are still reported.

## 2.3.3 — 2026-11-22

- ▶ on a widget extension: fixed "The file 'Resources' couldn't be opened
  because there is no such file". The gallery copy left out the empty
  Resources folder; it gets one, and an app project with no Resources folder
  builds too.

## 2.3.2 — 2026-11-22

- `Info-extra.plist` at a project's root goes into the app's Info.plist on
  Run and Export (the extra keys a Swift Playgrounds app keeps aside:
  UIBackgroundModes, BGTaskSchedulerPermittedIdentifiers, CFBundleURLTypes,
  usage descriptions…). Lists the project already has are joined; the app's
  identity (bundle ID, executable, version, App Groups) stays the project's.

## 2.3.1 — 2026-11-22

- Widget gallery: the names that go in your code no longer say "Nyxian".
  List the views as `extension WidgetGallery { static var items:
  [WidgetGalleryItem] }` inside `#if WIDGET_GALLERY` (was
  NyxianWidgetPreviews / NYXIAN_WIDGET_PREVIEW).

## 2.3.0 — 2026-11-22

- ▶ on a widget extension project opens a gallery of its widgets instead of
  an error. Nyxian builds a copy of the extension as an app ("<Name>
  Widgets"), without its @main, and shows each view the code lists in
  `NyxianWidgetPreviews` at its family's size (small, medium, large, extra
  large, circular, rectangular, inline), in System, Light or Dark look,
  refreshed every 15 s and on ↻. The copy gets the App Groups of the apps
  that embed the extension, so it shows the same shared data. The listing
  goes in `#if NYXIAN_WIDGET_PREVIEW`, which only the gallery compiles; with
  none, the gallery shows how to write it. On iPad the App Preview shows the
  gallery too.
- Previews (editor and gallery) also drop a widget's
  `#Preview(as:) { … } timeline: { … }` whole.

## 2.2.2 — 2026-11-22

- Widget extensions link with `-e _NSExtensionMain`, the entry point Xcode
  gives every app extension. Started from the Swift @main, the widget
  process trapped at launch (SIGTRAP in ExtensionFoundation) and iOS showed
  no widget in the gallery.

## 2.2.1 — 2026-11-22

- Exported .ipa: the app and its widget extension carry the Info.plist keys
  Xcode always writes (package type, supported platforms, DTPlatformName,
  DTSDKName, …) and the extension its display name. A widget built into the
  .ipa did not show in the widget gallery.

## 2.2.0 — 2026-11-22

- Widgets in the exported .ipa, like an Xcode widget target. Make a project
  with the widget's code and its @main WidgetBundle; in the app's Export
  .ipa › Extensions (widgets), switch it on. Export then builds it with the
  app and puts it in <App>.app/PlugIns/<Name>.appex (bundle ID
  <app ID>.<Name>, NSExtension com.apple.widgetkit-extension, the app's
  version and build), signed with its own entitlements plus the app's App
  Groups. Installed with that .ipa, the widget appears in the widget gallery.
- Export › Capabilities: App Groups (group.<bundle id>).
- A project used as an extension does not Run by itself (it would only be a
  widget); Nyxian says so.

## 2.1.2 — 2026-11-22

- Run: an app that cannot start, or closes within 15 s, is no longer
  silent. A message says so, with the signal (SIGSEGV, SIGABRT, SIGTRAP…)
  or exit code, and where its output is (Console, Kernel Log).

## 2.1.1 — 2026-11-22

- "Unknown error happened installing application": Nyxian now checks the
  app the way the installer does and says what is wrong (a bundle ID with
  spaces or "_", no executable or bundle ID in Info.plist, a missing
  executable, a MinimumOSVersion newer than the device). Otherwise the
  message says to build again or restart Nyxian.
- App Groups: preferences look up only "group." domains.

## 2.1.0 — 2026-11-21

- App Groups shared between apps, like iOS: an App Group in a project's
  Config/AppEntitlements.plist (com.apple.security.application-groups) is
  one folder for every app that declares it (<root>/Data/AppGroup/<group>):
  FileManager.containerURL(forSecurityApplicationGroupIdentifier:) and
  UserDefaults(suiteName:) both use it. With it an app and a second app that
  shows its widgets see the same data. Before, each app got a private copy
  (in a "(null)" folder). Groups not declared keep the old private folder.
  With sandboxed file systems, the app gets access to its groups' folders
  only.

## 2.0.0 — 2026-11-21

- Projects list › hold a project › "Rename…" (next to Export and Set App
  Icon…): the new name is saved in Config/Project.plist (NXDisplayName,
  and the app's CFBundleDisplayName / CFBundleName where they held the old
  name) and shows at once in the list and inside the project; the app takes
  it on its next build.
- Playgrounds Sync renames the project's .swiftpm too (and its
  Package.swift), and writes the move in the folder's .nyxian-renames.json:
  your other devices follow the package to its new name (and take the new
  name from it) instead of taking it as deleted.

## 1.99.0 — 2026-11-21

- In a project (folders and subfolders), a Select button in the top bar,
  left of Import: it starts selection (with "All" / "None"), like the
  menu's Select, which stays.

## 1.98.0 — 2026-11-20

- In a project (folders and subfolders), an Import button in the top bar,
  left of the "⋯" menu. The menu keeps its Import too.

## 1.97.0 — 2026-11-20

- Builds go on when you leave Nyxian (without closing it). On iOS 26+ it
  asks iOS for a continued processing task: the build keeps running in the
  background with its progress in the system's banner ("Building X ·
  37 %"), and stays a little longer so the app is installed and opened.
  Before iOS 26: the usual short background time (~30 s). A notification
  says how it ended (built and running / issues / cancelled) when Nyxian
  is not in front. iOS may still stop it (low battery, heavy load): then
  the build goes on when you come back.

## 1.96.0 — 2026-11-20

- Issue Navigator: a copy button (icon only) on every issue or message row,
  even "Contains no messages"; it copies "error: File.swift:12:5: message".
  The top bar's new copy button copies every issue, grouped by file.

## 1.95.2 — 2026-11-20

- Files list (folders and subfolders): "All" / "None" is now in the top
  bar, at the right, while selecting; the bottom bar of the iPad's side
  column still had no room for it. Bottom: Delete, Copy · Cut · Paste, ⋯.

## 1.95.1 — 2026-11-20

- Files list (folders and subfolders): "All" / "None" now shows. Nine
  buttons did not fit the bar, so the last one was left out; Duplicate,
  Compress and Share are now in a "⋯" button.

## 1.95.0 — 2026-11-20

- Selection mode in lists (two-finger slide or Select): the toolbar's
  "All" selects everything and turns into "None" (deselects everything).
  Files list: a Paste button joins Delete, Copy, Cut, Duplicate, Compress
  and Share. Projects list: Copy and Paste buttons join Delete, Duplicate,
  Export and Show in Files (Paste makes copies with their own name and
  bundle ID).

## 1.94.0 — 2026-11-20

- App Preview (iPad) starts paused: opening a project or a Swift file
  builds nothing. ▶ in the panel's bar loads the app (↻ reloads it while it
  shows, restarting it). New ⏸ button pauses it: a build it started is
  cancelled, the app is closed and its last picture stays. Hiding the panel
  pauses it too; showing it again keeps it paused until ▶.

## 1.93.0 — 2026-11-20

- Playgrounds Sync with several devices (iPad + iPhone, same Playgrounds
  folder): projects now end up identical. Each .swiftpm carries an exact
  copy of the Nyxian project in a hidden .nyxian folder; another device
  takes that copy as is (files deleted or moved, Config, the app icon in
  Config/AppIcon.png, Info). Before, only what a .swiftpm holds came across,
  nothing was ever removed, and the icon could stay behind. A first pairing
  with the same contents is no longer a conflict (the newer device used to
  overwrite the package with its own copy). Edits made in Swift Playgrounds
  still come in (their Swift files over that copy).
- Playgrounds Sync › App projects › tap one: "Send This Device's Version"
  or "Use the Playgrounds Version" (the replaced one goes to the backups).

## 1.92.0 — 2026-11-19

- While a project builds (▶), the bar shows the percentage left of the
  hammer ("37 %", in real time, from the same progress the circle draws;
  "Installing" while it installs). Informative only: it takes no taps.
- R packages for iOS now built: curl, png, jpeg, openssl, s2, systemfonts,
  textshaping, ragg, gdtools (survminer's and flextable's dependencies).

## 1.91.1 — 2026-11-19

- R from Nyxian Shell no longer stops with "Fatal error: cannot create
  'R_TempDir'": R gets a temporary folder that exists and can be written.
- R Console no longer shows the old utils/stats warnings: 1.91.0 bundled an
  old nyxian_r (the Python runtime was cached since 1.88.0); the runtime now
  carries nyxian_r's code and Rprofile.site from this repository and is
  rebuilt whenever they change.
- R packages for iOS: C libraries built for iOS (libpng, libjpeg, libtiff,
  libwebp, freetype, harfbuzz, fribidi, plus openssl and curl) for png,
  jpeg, curl, openssl, s2, systemfonts, textshaping, ragg and gdtools
  (survminer needs png/jpeg/curl through gridtext; flextable needs gdtools).
  V8 stays out: its JavaScript engine needs JIT.

## 1.91.0 — 2026-11-19

- Python panel: an **R** section between Python and Terminal — R Console,
  R Packages (installed by you and those that come with R: search, help
  index, load, show files, remove — warning which installed packages use
  it —, + to install), Install R Package (CRAN)…, Run R Script (.R)…,
  Shell in R Library, Search R Help…, Build R Package for iOS…. R HOME and
  R LIBRARY in Folders.
- Updating Nyxian brings R's fixes by itself: Nyxian's own packages
  (nyxian-r, rpy2) are taken from the new runtime even over a copy
  installed with pip; no `pip install --upgrade nyxian-r` needed.

## 1.90.0 — 2026-11-19

- R: help pages (`?lm`, `help(...)`) open as HTML in Nyxian's preview
  (`options(nyxian.help = "text")` prints them as text).

## 1.89.3 — 2026-11-19

- R: plots open in the preview without the "ValueError: rternalized …"
  message (the bridge's functions return TRUE instead of rpy2's NULL).

- R starts quietly: no default packages at R's own start (it warned that
  utils and stats were not found), attached right after by nyxian_r.
- The nyxian-r wheel's version is R's plus nyxian_r's revision
  (4.6.2.22…), so `pip install --upgrade nyxian-r` replaces an older copy
  (one installed with pip is kept over the bundled one).

## 1.89.2 — 2026-11-19

- R: install.packages() downloads verify HTTPS with certifi's certificates
  (Python on iOS has no system store: every download failed and it offered
  to build packages already built); R's libcurl uses them too.

## 1.89.1 — 2026-11-19

- Python start: a Java .class file is no longer taken for a binary to sign
  (R's share/java/getsp.class stopped Python with "Could not sign
  getsp.class"); R for iOS no longer carries those Java helpers.

## 1.89.0 — 2026-11-19

- R packages for iOS: the iOS Wheels workflow's `rpkgs` input builds CRAN
  packages and their dependencies for R for iOS (`tools/fork/ios-r/
  build_rpkg.sh`: R for the Mac runs the install, the iOS toolchain
  compiles) and publishes them on the ios-r-packages release.
- In R, `install.packages()` installs them with the dependencies they lack
  into site-packages/nyxian_r_library (signed like pip's packages: Nyxian
  offers a fresh window); one not built yet is offered for building.
- `iosbuild r NAME…` and Settings › Toolchain › iOS Builds › Build R Package….

## 1.88.0 — 2026-11-19

- R for iOS comes inside Nyxian: the Python runtime includes nyxian-r (R
  4.6.2), rpy2 and cffi, so `R` and `Rscript` work without downloading
  anything; also slycot + control and tesserocr. The IPA grows by ~40 MB.
- R in Nyxian: starts without running other processes (rpy2's Rscript
  lookups replaced), the shell hook is in place before R starts, default
  packages are attached, R's messages print as in R, and Rprofile.site's
  replacements can no longer stop a package from loading.
- Windows (iPad layout): the resize corner is visible in light and dark mode
  (a tinted corner with an arrow) and stays above the focus overlay.

## 1.87.0 — 2026-11-19

- R for iOS: R 4.6.2 compiled for iOS (libR, BLAS/LAPACK, modules, base
  packages' compiled code; R code and databases from R for the Mac),
  `system()`/`popen()` in R's C code go to Nyxian Shell (`nyxian_ios.h`),
  Flang's runtime linked into the Fortran libraries, libraries found with
  @rpath. Packed as a wheel `nyxian-r` with the `nyxian_r` module (rpy2 in
  ABI mode, the bridge for Rprofile.site's substitutes, an R console).
- Nyxian Shell: `R` and `Rscript` commands.

## 1.86.2 — 2026-11-19

- "Open New Window" after pip signs the new binary modules first, as opening
  Python does (the reopened window skipped that step, so slycot/tesserocr
  failed with "code signature invalid" / "missing code signature").

## 1.86.1 — 2026-11-19

- iOS Wheels workflow: Fortran packages skip their own before-build (slycot's
  fetches OpenBLAS for Mac/Linux) and the pure-Python trial on the Mac.
- R for iOS: `tools/fork/ios-r/Rprofile.site`, first draft of the
  substitutes for what R runs as other processes (system/system2 through
  Nyxian Shell, parallel in sequence, install.packages from iOS builds,
  browser/help/pager/plots through Nyxian, q() ends only the R session).

## 1.86.0 — 2026-11-19

- R for iOS, stage 1 (workflow "R for iOS", `tools/fork/ios-r/build_r.sh`):
  R for the Mac, R's libraries for iOS and R configured for iOS with the Mac
  build's run-time test results.
- native.sh recipes for R's libraries: xz, pcre2 (without JIT), OpenSSL,
  curl.

## 1.85.0 — 2026-11-19

- iOS Wheels workflow: Python packages with Fortran code (first: slycot, the
  SLICOT library behind python-control). flang for iOS, Flang's runtime and
  the LAPACK built for iOS go into the wheel build; numpy.f2py runs on a Mac
  Python with the same numpy (`tools/fork/ios-wheels/patch_f2py.py`).

## 1.84.7 — 2026-11-19

- iOS Wheels workflow: wheels copied from other indexes (scipy from Flet…) get
  their binaries signed ad-hoc too, like the ones it builds.

## 1.84.6 — 2026-11-19

- Fortran for iOS: flang-rt now builds; its library and its Fortran modules
  for iOS are picked up from where LLVM installs them.

## 1.84.5 — 2026-11-19

- Fortran for iOS: flang-rt's sources include libc's shared headers it needs.

## 1.84.4 — 2026-11-19

- Fortran for iOS: flang-rt leaves out runtime trampolines (only used by code
  built with -fsafe-trampoline): they need executable memory written at run
  time, which iOS does not allow.

## 1.84.3 — 2026-11-19

- Fortran for iOS: flang-rt's EXECUTE_COMMAND_LINE answers "not supported" on
  iOS instead of calling system(), which iOS does not have.

## 1.84.2 — 2026-11-19

- Fortran for iOS: links Fortran code with Apple's clang and Flang's runtime
  built for iOS (CMake's Fortran checks failed); flang-rt builds without the
  macOS minimum-version flag its CMake adds on every Apple platform.

## 1.84.1 — 2026-11-19

- iOS Wheels workflow: with your Mac off it uses GitHub's Xcode 27 Mac, like
  the app build (macos-15 had no free runner and the job was cancelled).

## 1.84.0 — 2026-11-19

- Builds for iOS can be sent from Nyxian for three kinds: Python wheels,
  C/C++ libraries and Fortran libraries.
  - Nyxian Shell: `iosbuild python|c|fortran NAME… [--rebuild]`.
  - Settings › Toolchain › iOS Builds (was iOS Wheels): Build Python Wheel…,
    Build C/C++ Library…, Build Fortran Library… ("Build Again" replaces an
    existing one).
- iOS Wheels workflow: `fortran` input (experimental): LLVM Flang from Homebrew
  compiles for arm64-apple-ios; recipes `flang-rt` (Flang's runtime built for
  iOS, needed to link Fortran code) and `lapack` (Reference-LAPACK with BLAS,
  CBLAS, LAPACKE). A dispatch builds only what it names; the run fails when
  something did not build, so Nyxian's notice says so. It no longer runs on
  every push.

## 1.83.1 — 2026-11-19

- iOS Wheels workflow: the binaries of every wheel it builds get an ad-hoc code
  signature (`tools/fork/ios-wheels/sign_wheel.sh`); Nyxian refused tesserocr's
  unsigned `.so` ("missing code signature").

## 1.83.0 — 2026-11-19

- iOS Wheels workflow: builds C and C++ libraries for iOS
  (`tools/fork/ios-wheels/native.sh`: CMake, Meson or autotools; arm64 device,
  iOS 13.0; static `.a`, headers and pkg-config files). Recipes for Leptonica
  and Tesseract, or any source archive / git URL. Each library is published on
  the `ios-native` release and reused from there. Run it alone with the
  `native` input (or `native:<lib>` in the package list); a Python package that
  links one (tesserocr) gets its libraries first, linked into its wheel.

## 1.82.1 — 2026-11-18

- iOS Wheels workflow: a universal wheel whose code does not compile on Python 3
  (an old Python 2-only package, like `tesseract` 0.1.3 on PyPI, which is not OCR)
  is no longer published.

## 1.82.0 — 2026-11-18

- **After `pip install` works, Nyxian says so and offers "Open New Window":**
  the window closes and a new one opens, where the package imports at once
  (its compiled parts get signed when a window opens). In Nyxian Shell a new
  Shell opens; after the pip install window, a Python console. "Not Now"
  keeps the window.

## 1.81.2 — 2026-11-18

- The terminal's classic paste key is the default again: iOS's paste button
  did not respond in the key bar (it lives in the keyboard's window). It is
  an option: Settings › Customization › iOS Paste Button (terminal). With
  Settings › Apps › Nyxian › Paste from Other Apps › Allow the classic key
  does not ask.

## 1.81.1 — 2026-11-18

- The terminal's paste button showed blank and did nothing: iOS switches off
  a paste button whose colors are see-through, and the key bar used a
  translucent fill. It now has opaque colors (light and dark) and the keys'
  height.
- Settings › Customization › **Classic Paste Key (terminal)**: the old key
  instead of iOS's button. With Settings › Apps › Nyxian › Paste from Other
  Apps › Allow, it does not ask either.

## 1.81.0 — 2026-11-18

- **Paste without the permission prompt:** the paste key of the terminal's
  key bar (Nyxian Shell, Python, …) is iOS's own paste button
  (`UIPasteControl`). iOS never asks "Allow paste?" for it, because you tap it
  yourself. Pasted text is sent as before (bracketed paste when the program
  asked for it; several lines run one by one in Nyxian Shell).

## 1.80.2 — 2026-11-18

- **pip repairs itself:** if pip was uninstalled or only part of it is left
  ("No module named 'pip._internal'"), the next `pip` command puts back the
  copy that comes with Python (ensurepip's wheel) and goes on.
- Unpacking the Python runtime reinstalls pip when `pip/_internal` is
  missing; a leftover empty `pip` folder used to hide that pip was gone, so
  Reinstall Python Runtime did not bring it back.

## 1.80.1 — 2026-11-18

- **Nyxian Shell: pasting several lines runs them one by one.** They were
  joined into a single line, so pasting `pip uninstall -y lxml` and
  `pip install lxml` became `pip uninstall -y lxml pip install lxml`, which
  uninstalled pip itself.
- pip in Nyxian never uninstalls pip, setuptools or wheel (it says so and
  goes on with the rest). If pip is gone: Python panel › Reinstall Python
  Runtime puts it back (your packages stay).

## 1.80.0 — 2026-11-18

- **pip finds an older version that works on iOS:** when the version pip
  chose has no iOS wheel (e.g. lxml 6.1.3), Nyxian's pip looks in PyPI,
  BeeWare, Flet and the fork's ios-wheels release for the newest version that
  does have one for this Python (lxml 6.1.1) and asks "Install lxml 6.1.1?
  [Y/n]". If pip then cannot resolve the iOS dependencies those builds pin
  (flet-libxml2 / flet-libxslt), it installs them and the package one by one
  (`--no-deps`), as done by hand for lxml. Only when no version has an iOS
  wheel does it offer the build on your Mac / GitHub's.

## 1.79.1 — 2026-11-18

- pip: "[Errno 45] ios does not support processes … installing build
  dependencies for X" (pip trying to build X from source, e.g. lxml 6.1.3)
  is recognized as a missing iOS wheel too, so the message and the offer to
  build it appear.

## 1.79.0 — 2026-11-18

- **pip says when there is no iOS wheel:** when a package can't be installed
  because it has to be compiled (C, C++, Fortran, Rust) and no iOS wheel
  exists (PyPI, BeeWare, Flet, the fork's ios-wheels release), Nyxian's pip
  says so in plain words instead of leaving only the long build error.
- **…and offers to build it:** Nyxian asks; if you approve, it starts the
  "iOS wheels" workflow of the fork with those packages and tells you when the
  wheel is ready (then `pip install` again) or if the build failed. Needs a
  GitHub token with "Actions: Read and write" on doctoralvarez/Nyxian,
  saved in Settings › Toolchain › iOS Wheels (Keychain only; never given to
  Python or to the packages you install).
- **The iOS wheels workflow uses your Mac first** (online check with
  RUNNER_STATUS_TOKEN, as for the app build), else GitHub's Mac; Homebrew's
  Python 3.14 when setup-python can't install it on your Mac.

## 1.78.0 — 2026-11-18

- **Settings › Customization › This Device** (under Live Issues): the model
  code Nyxian sees (`iPhone19,4`, `iPad16,5`, …) with its common name (iPhone
  18 Pro Max, iPad Pro 13" (M4), iPhone Duo, …), the screen size in inches,
  the screen right now in points and pixels, iOS version, RAM and the layout
  Nyxian uses (on iPhone Duo also which screen is in use). Tap to copy.
  Covers iPhone 11 to iPhone 18 / Duo and iPads from 2021 on.

## 1.77.0 — 2026-11-18

- **iPhone Duo:** Nyxian recognizes it (iPhone19,4). On its large inner screen
  iOS still reports a phone, so every "iPad layout?" check now asks
  `NXForkIsPadLayout()`: started on the inner screen, Nyxian uses the iPad
  layout (side-by-side file list and editor, floating app windows with close
  and maximize, larger fonts, ...). On the outer screen it stays the iPhone
  layout. The layout is chosen when Nyxian starts; opening or closing the
  phone later shows a note to reopen Nyxian. Settings › Customization ›
  iPhone Duo Layout (only on iPhone Duo): Automatic, iPad or iPhone.
- **Built with Xcode 27 (iOS 27 SDK)** on GitHub's `xcode-27` Mac: apps built
  with older SDKs run letterboxed on iPhone Duo's inner screen. The repository
  variable `NYXIAN_RUNNER = macos-latest` goes back to the Xcode 26 Mac.

## 1.76.0 — 2026-11-17

- **Build Times in the Issue Navigator** after every build: the total and each
  stage (prepare, Swift compile, C / Objective-C compile, link, other build
  work, sign and install), each with a bar, the previous build's time and the
  difference, plus the settings it ran with (threads, Low Power Mode, heat,
  Incremental, One Pass, daemon), to compare them. Jobs that run side by side
  also show their added-up time. A Run with nothing changed says "Up to date".

## 1.75.0 — 2026-11-17

- A build started in **Low Power Mode**, or while iOS is slowing the device
  down because it is **hot**, leaves a warning under "Device" in the Issue
  Navigator saying why it may be slower (the result is the same). Replaced on
  every build; nothing when all is normal.

## 1.74.0 — 2026-11-17

- **iPhone: a lower title bar for apps** (32 pt instead of 50, smaller title),
  so the app gets more of the screen.
- **iPhone: close and minimize buttons in that bar** (red ✕ and yellow −, at
  the left), like the iPad shows close and maximize. Minimize sends the app to
  the background the same way as pulling the bar down (which still works).

## 1.73.0 — 2026-11-17

- **Crash while opening a big Swift file:** the live Swift checks (issues while
  typing, completion, parameter help, symbols) ran on a background thread with
  512 KB of stack; the Swift type checker goes deep on long SwiftUI files and
  could run off it, closing Nyxian. They now run on a thread with a 64 MB
  stack.
- **Settings › Customization › Live Issues (check while typing):** turn it off
  and the editor no longer runs the compiler while you type (errors still show
  when you build).
- Live checking reads the text on the main thread, and checks a file with
  #Preview with those blocks blanked out (no "PreviewsMacros" error while
  typing).

## 1.72.2 — 2026-11-17

- Kernel log: no more `issue failed: …/SystemData`. Programs with host access
  are given every folder of the app container, and the list included
  SystemData, the system's own folder there, which iOS never lets an app share
  (nothing used it, the message was harmless). It is now left out, as the
  recovery terminal already did.

## 1.72.1 — 2026-11-16

- **No more silent "Failed to run project."** Compiler errors without a file
  ("could not build module", "unable to open output file", ...) were dropped;
  they now show under Internal. A step that fails without any message says
  which one and on which file (e.g. the compiler crashed or ran out of
  memory).
- A build that fails without any error in the code is done once more from a
  clean state (the project's object files and Nyxian's build notes removed,
  compiled file by file). If that still fails, what the compiler printed is
  shown under Internal. Meant for projects that build on one device and not
  on another because of files left by an earlier build.

## 1.72.0 — 2026-11-16

- **Only the Swift files that changed are compiled again.** A file whose
  change is only inside bodies (a view's `var body { ... }`, a function, an
  initializer, a computed property) is compiled alone; the others keep their
  object files. A change other files can see (a type, a stored property, a
  signature, ...) or a Swift file added or removed compiles everything, as
  before. If such a build then fails without an error in the code (e.g. the
  link), it is done again whole at once.
- **Run with nothing changed opens the installed app at once:** no compiling,
  linking, signing or installing (every file of the project, the build flags,
  the bundle id and the Nyxian build must be the same, and the app installed).
- Swift in One Pass, Automatic: now only with Incremental Build off (then
  every build compiles everything); with it on, compiling only what changed
  is faster for edit and run. On still forces One Pass.

## 1.71.0 — 2026-11-16

- **New names for the app test switches.** Programs now start with
  `REVISAR_STOREKIT=1` and `REVISAR_ICLOUD=1`. The Permissions switches are
  called **Review StoreKit** and **Review iCloud**. The older variables
  (`Simulate_*`, `NYXIAN_*`) are still set so apps not updated yet keep working.

## 1.70.2 — 2026-11-16

- **#Preview no longer stops a build** ("plugin for module 'PreviewsMacros'
  not found": that macro plugin only ships with Xcode). A Swift file with
  #Preview is compiled from a copy in the project cache where those blocks are
  blanked out (same lines and columns); its errors show on the real file.
- **SwiftUI overlays are found again:** the iOS 27 SDK has every
  `_X_SwiftUI` overlay as a framework (System/Library/Frameworks), but they
  were only looked for in usr/lib/swift, so none was imported —
  "cannot find type 'PhotosPickerItem' in scope" (also SpriteView, Map,
  VideoPlayer, …). Added: .photosPicker, WebView / WebPage, LocationButton,
  RealityView.

## 1.70.1 — 2026-11-15

- **Fix: projects with two or more Swift files failed** ("Failed to run
  project.") with Swift in One Pass. With `-num-threads` the compiler's extra
  object files were not where the link looked for them. One Pass is now a
  plain `-wmo` (one object file, handled like file-by-file builds).
- Safety net: if a one-pass build still fails with no error in the code, it
  is compiled again file by file at once (a warning says so) and Automatic
  stops using One Pass on this device; choosing an option tries it again.

## 1.70.0 — 2026-11-15

Faster builds with the extra memory (Increased Memory Limit):

- **Running a project you did not change no longer compiles its Swift again.**
  The "nothing changed" check (1.x, incremental build) looked for the wrong
  job type, so Swift was always compiled. It now reads the Swift jobs' own
  sources and object files, and also checks that no Swift file was added or
  removed since the last good compile; then only the link runs.
- **Settings › Toolchain › Speed › Swift in One Pass** (Automatic / On / Off):
  all Swift files compiled in a single run (`-wmo`), so SwiftUI and the other
  frameworks are loaded and the code is type-checked once, not once per file;
  with `-num-threads` each file's machine code is made in parallel (their
  object files get fixed paths in the project cache). Automatic: on with two
  or more Swift files and Increased Memory Limit (or 4 GB or more).
- **All Cores with More Memory** (on): the efficiency cores are used too, for
  C / Objective-C files and the one-pass code generation; the Threads stepper
  goes up to every core. The Speed section shows the memory limit.

## 1.69.0 — 2026-11-15

- **Apps run inside Nyxian follow light / dark mode.** Their scene never got
  a user interface style, so `@Environment(\.colorScheme)` and dynamic colors
  stayed in one mode (in Swift Playgrounds they follow the device). The scene
  now starts with the current mode and gets every change.
- **Settings › Customization › Appearance:** Automatic (follows the device),
  Light or Dark — for Nyxian itself and for the apps it runs.
- **Reorder by holding and dragging:** hold a project and drag it up or down
  (inside its section) in the Projects list, and the same for files and
  folders inside a project, in every folder and subfolder. Each list keeps
  its own order; new items go to the end. Off while selecting several and
  in read-only lists.

## 1.68.0 — 2026-11-14

- The simulation variables are now **`Simulate_StoreKit=simulate`** and
  **`Simulate_iCloud=simulate`**, so an app's code never has to name Nyxian.
  The older `NYXIAN_STOREKIT` and `NYXIAN_ICLOUD` are still set, so apps not
  updated yet keep working. Settings › Permissions shows the new names.

## 1.67.2 — 2026-11-14

- **Closing a Swift file right after opening it no longer freezes Nyxian.**
  When a file opens, Nyxian checks its code in the background (a Swift check
  can take several seconds). Closing the editor released the language server
  on the main thread, which had to wait for that check to finish, so the app
  hung. The release now never waits: while a check runs it is only noted, and
  the check frees the memory itself when it ends.

## 1.67.1 — 2026-11-13

- The private `-cert.ipa` carries the paid signing certificate (iPhone
  Developer: JESUS RAMON ALVAREZ FELIX, team 76Z2B8RZM9, until 2027-11-13)
  from `nyxian-sdk/signing/`. No code change: a new version so the backup
  makes a new `-cert.ipa` (an existing name is never replaced).

## 1.67.0 — 2026-11-13

- **Playgrounds Sync › Bundle identifiers**: **Set Bundle IDs Now** gives
  every synced Swift app project (its switch on) `com.<username>.<AppName>`
  — the organization from Customization › Credentials (`com.mioftalmologo`),
  the app's own name without spaces — after listing every change, then syncs
  so the `.swiftpm` in Playgrounds gets it. **On every sync** does it before
  each sync, and again after a sync that imported projects.
- `NYXIAN_FORK_VERSION` was still 1.63.0 since 1.64.0 (the IPAs were named
  1.63.0-<commit>); it is now current.

## 1.66.0 — 2026-11-13

- **Sync with Swift Playgrounds in iCloud**: import menu › **Playgrounds
  Sync…** — choose iCloud Drive › Playgrounds once in Files (kept as a
  bookmark, no iCloud entitlement needed). Every Swift app project is kept in
  step with a `.swiftpm` there, both ways, with the existing .swiftpm
  importer and exporter: Swift Playgrounds on the other devices sees
  Nyxian's projects, and its changes come back.
- **When**: opening Nyxian, coming back to it or to the projects list (never
  while a project is open), and Nyxian → Playgrounds when Nyxian goes to the
  background; also **Sync with Playgrounds Now**.
- **Both sides changed**: the newer one wins; the other one is first copied
  to `Playgrounds Sync Backups` (Show Backups in Files).
- **Deleting never crosses over**: a project deleted in Nyxian leaves its
  package (it is not imported again); a package deleted in Playgrounds turns
  that project's sync off. Each project has its own switch.
- Files still in iCloud are downloaded first; a package that is not down
  within a minute waits for the next sync.
- New file `Nyxian/UI/ForkPlaygroundsSync.swift` (1.0.1); `ContentView.swift`
  1.40.0.

## 1.65.1 — 2026-11-13

- **Nyxian no longer steals LiveContainer's URL scheme**: `Info.plist`
  declared `livecontainer://` (left over from LiveContainer's code). With
  LiveContainer installed too, iOS could hand LiveContainer's relaunch URL to
  Nyxian, so launching an app in LiveContainer opened Nyxian. Nyxian now
  declares only its own `nyxian://` scheme. Nothing in Nyxian handled
  `livecontainer://`, so nothing else changes.

## 1.65.0 — 2026-11-13

- **Test iCloud backup inside Nyxian**: Permissions › (program) › new
  **Simulate iCloud** switch (on by default). The program starts with
  `NYXIAN_ICLOUD=simulate`; Nyxian has no iCloud entitlement for its programs,
  so an app reads that variable and uses a local folder instead of iCloud
  (the Myopia app's simulated backup). Off: the app sees no variable.

## 1.64.0 — 2026-11-13

- **Test in-app purchases inside Nyxian**: Settings › Management ›
  Permissions › (program) has a new **Simulate StoreKit** switch, on by
  default. A program starts with the environment variable
  `NYXIAN_STOREKIT=simulate`; StoreKit cannot reach the App Store from inside
  Nyxian, so an app reads that variable and uses its own simulated store
  (the Myopia app's `TiendaSimulada`). Off: the app sees no variable.

## 1.63.0 — 2026-11-12

- **Export .ipa › Capabilities**: switches for **iCloud**, **Increased Memory
  Limit** and **Extended Virtual Addressing**. They write the entitlements
  into `Config/AppEntitlements.plist` (iCloud: container `iCloud.<bundle id>`,
  services CloudKit and CloudDocuments).
- **The export signs `Config/AppEntitlements.plist` into the app** (ad-hoc,
  with Nyxian's ZSign) so SideStore or another signer sees the entitlements
  the app asks for and keeps the ones its App ID and profile allow.
- A new check warns when the code uses iCloud (CKContainer,
  NSUbiquitousKeyValueStore, ubiquity containers, CloudKit Core Data) and
  iCloud is off; its fix turns it on.

## 1.62.4 — 2026-11-12

- Settings › Management › Memory: a `get-task-allow` row that checks the
  entitlement reading itself works.

## 1.62.3 — 2026-11-12

- Fixes the build of 1.62.x: a missing brace in the new Memory row of
  Settings › Management.

## 1.62.2 — 2026-11-12

- The memory entitlements are written into the IPA by a workflow step after
  `make all` instead of in the Makefile: changing the Makefile changed the
  LLVM cache key, so the toolchain was being rebuilt from scratch.

## 1.62.1 — 2026-11-12

- **Builds can run on your own Mac.** With the repository variable
  `NYXIAN_RUNNER` set to `self-hosted`, the build job runs on a self-hosted
  runner (`self-hosted`, `macOS`, `ARM64`) instead of GitHub's Mac (whose
  Apple Silicon machines keep cancelling jobs for lack of capacity). Pull
  requests always use GitHub's Mac.

## 1.62.0 — 2026-11-12

- **More memory for Nyxian when it is sideloaded.** The IPA was archived
  without signing, so it carried no entitlements at all and SideStore (or
  another signer) never asked for Increased Memory Limit or Extended Virtual
  Addressing, although `Nyxian.entitlements` lists them. The workflow now
  writes `tools/fork/sideload.entitlements` into Nyxian and LiveProcess
  with ldid (a step after `make all`; in the Makefile it changed the LLVM
  cache key and forced a full LLVM rebuild) (get-task-allow, increased-memory-limit,
  extended-virtual-addressing); the signer requests them for the App ID and
  keeps those the account allows.
- **Settings › Management › Memory**: Nyxian's memory limit (about), in
  use, still available, the device's RAM, and whether its signature has
  Increased Memory Limit and Extended Virtual Addressing (Active / Not
  active), updated every second.

## 1.61.0 — 2026-11-12

- **Exports carry nothing of Nyxian.** `Config/Entitlements.plist` holds
  Nyxian's own entitlements (`org.emexlabs.nyxian.*`), which only let Nyxian
  run the app on the device:
  - **.swiftpm**: already left the whole `Config` folder out (unchanged).
  - **Project .zip** (Projects › Export, multi-select Export): no
    `Config/Entitlements.plist`; Nyxian writes it back when the zip is
    imported and the project opened.
  - **Export .ipa**: Nyxian's entitlements are no longer appended to the app
    binary, and a blob left by an earlier run is removed.
- **Apple entitlements of the app**: new file template "App Entitlements"
  (`Config/AppEntitlements.plist`, commented examples: iCloud, App Groups,
  HealthKit, push). Export .ipa shares `<app>.entitlements` next to the .ipa
  for the signer; it travels in the project zip.

## 1.60.1 — 2026-11-12

- **@State error is back fixed** ("external macro implementation type
  'SwiftUIMacros.StateMacro' could not be found"). The SDK fix that turns
  @State back into SwiftUI's property wrapper was remembered with a marker,
  so it was skipped when the SDK was unpacked again later or was still
  downloading at launch. It now checks the SwiftUI interfaces themselves
  (size and date) after Nyxian has its SDK and before every build, clears
  the cached SwiftUI modules when they changed, and only remembers a fix
  that fully worked.

## 1.60.0 — 2026-11-12

- **App Preview panel** (iPad, app projects): the running app in a panel at
  the right of the editor, like the preview of Swift Playgrounds — no
  `#Preview` or `PreviewProvider` needed. It builds and opens once when the
  project opens. Editing Swift code pauses it (a still picture stays);
  saving (⌘S) builds again and, without errors, the app comes back; with
  errors it stays paused. Top bar: ↻ reload and hide; the editor bar has a
  button to show it again. Settings › Customization › "App Preview" turns
  it on or off. The window server keeps that app's window docked in the
  panel (it opens there, snaps back after a drag or rotation, and is put
  away — still running — when the panel or the project closes).

## 1.59.0 — 2026-11-11

- **Projects list icons**: a newly assigned icon shows. Drawn icons were
  kept by bundle identifier and never redrawn; they are now keyed by the
  icon file and its date, and pull to refresh drops them. Icons are also
  found in an `AppIcon.appiconset` inside the project, and Python, Java and
  Node.js projects show theirs when they have one.
- **Pull to refresh is instant** in the projects list and in every folder
  and subfolder of a project (no half-second wait or fade-in). Lists also
  read the disk again when they show again (back from a project, a
  subfolder or the editor) and when Nyxian comes back to the front.

## 1.58.0 — 2026-11-11

- **Swipe actions in the file list** of a project (files and folders):
  swipe to the left shows **Delete** (it asks before deleting; a long swipe
  does not delete by itself); swipe to the right shows **Export** (share
  sheet) and **Edit** (a file opens in the code editor, a folder is
  renamed). Not shown in read-only lists, and Delete is hidden there too.

## 1.57.1 — 2026-11-11

- **Library projects** no longer crash Nyxian when created: a library was
  not among the valid project configurations, so creating one hit an
  assertion.
- **Projects selection**: the bottom bar (Delete, Duplicate, Export, Show in
  Files, Select All) now shows after a two-finger slide, and the title goes
  back to "Projects" after deleting or any other action (it stayed on
  "N Selected").
- **Organization identifier** of new projects (App, Command Line Tool,
  Python, Java, Node.js, Library…) is `com.<Credentials username>` —
  `com.mioftalmologo` — so only the Product Name is needed; it follows the
  username when it changes, unless another identifier was typed on purpose.

## 1.57.0 — 2026-11-11

- **New app icon** (code braces, a prompt and an orange gear on dark navy)
  is the fork's default icon. Nyxian's original icon stays as an option,
  "Classic", in Settings › Customization › App Icon (with Drawn, Nyxcat…).
- Pull down to refresh works in every folder of a project, also in short
  lists (they did not bounce, so they could not be pulled).

## 1.56.1 — 2026-11-11

- Builds again: the search for the file ▶ runs in a script project is
  written as one lookup after another (the compiler gave up on one long
  `??` chain).

## 1.56.0 — 2026-11-11

- **Projects list**
  - Pull down to read the projects and their icons again.
  - A two-finger slide selects several projects (as in Files or Mail); a bar
    at the bottom has Delete, Duplicate (with its own name and bundle
    identifier), Export (a .zip of each project, or one app as .swiftpm),
    Show in Files and Select All; Done ends it.
- **Files list**: the selection bar (also after a two-finger slide) has
  icons for Delete, Copy, Cut (moves on Paste), Duplicate, Compress (a .zip
  in this folder) and Share/Export, plus Select All.
- **Templates**
  - **Library** can be chosen: Swift, Objective-C, C or C++, built as
    `libNAME.dylib` (Run signs it and says where it is; Export shares it).
  - **Java**: a project with `Main.java` and a README; ▶ compiles and runs
    with miniJVM; `.jar` tools in the Shell and the file list.
  - **Node.js**: a project with `main.js` and `package.json`; ▶ runs it with
    Node 18; npm in the Shell.
  - Java and Node.js projects get sections ("Java", "Node.js") and icons of
    their own in the list; Libraries too.

## 1.55.0 — 2026-11-11

- **App switcher in landscape**: it rises from the bottom up to just below
  the top safe area and its tiles get smaller so they fit (they were cut
  off); rotating with it open closes it.
- **Credentials > Username** defaults to `mioftalmologo` (the old default
  "Anonym" / "Anonymous" or an empty name is replaced once).
- **.swiftpm icons both ways**: a package whose icon is Swift Playgrounds'
  placeholder (`appIcon: .placeholder(icon: .leaf)` with
  `accentColor: .presetColor(.green)`) gets that icon drawn like Playgrounds
  (white glyph on the accent color) instead of none; projects imported
  before get it the first time the list shows them. On export it goes back
  as the same placeholder unless the icon was changed in Nyxian (then as
  the picture, `appIcon: .asset("AppIcon")`).

## 1.54.0 — 2026-11-11

- **File pickers in apps Nyxian runs** (SwiftUI `.fileImporter`,
  `UIDocumentPickerViewController`) could fail, hang or not let you pick
  several files, while the same app worked in Swift Playgrounds. Picking
  "in place" hands the app a security-scoped URL issued for Nyxian, not for
  the app running inside it. Pickers now hand over copies (like
  LiveContainer's "Fix File Picker"); folders are still opened in place.
  Apps need no change: `startAccessingSecurityScopedResource()` simply
  returns false for a copy.

## 1.53.0 — 2026-11-10

- Python could still stay on "Installing python3…" until Nyxian was closed
  (and then unpack again on the next launch). Installing a launcher in
  `usr/bin` through Nyxian's service now waits at most 12 s per attempt; a
  call that does not answer counts as a failed attempt (retried, then
  reported as an error instead of waiting forever).
- The "Preparing…" window of Python and Node.js has **Hide (keeps
  preparing)**: no need to close Nyxian; a notice says when it is ready.
- The signing report is written in the background and only reads the
  signatures (building an identity could sign a file again and hold up a
  launch).
- **Java in Shell** opens an interactive Shell that starts with
  `java -version` and a tip, instead of a window that printed the version
  and ended (it looked like an error).

## 1.52.0 — 2026-11-10

- `node` and `java` now start from Nyxian Shell (confirmed on the iPhone).
- Java no longer prints mimalloc's "unable to allocate aligned OS memory
  directly" warning: the `java` launcher (and Java's environment) asks
  miniJVM's allocator for 64 MiB reservations instead of 1 GiB, which iOS
  refuses, and not to print warnings.
- Python could stay on "Preparing…" or "Installing…" until Nyxian was
  closed: it could be signing while Node.js or Java were signing in the
  background. Python, Node.js and Java are now prepared one at a time; while
  waiting it says so.

## 1.51.0 — 2026-11-10

- Nyxian Shell used Nyxian's posix_spawn but programs still did not start,
  and the host still never saw the request. Nyxian's posix_spawn first reads
  the program (inside python3) to check its signature; python3's file sandbox
  did not include `usr/bin`, where node and java live, so the check failed
  and the request was refused right there. python3 may now read `usr/bin`
  (only its launcher is signed again, once). Programs the Shell starts
  inherit this sandbox, so they can read their own executable too.

## 1.50.0 — 2026-11-10

- **Probable cause of "could not start (Operation not permitted)"** in
  Nyxian Shell: the host never even saw the request (no "what Nyxian saw").
  The Shell called posix_spawn through ctypes, which looks it up with dlsym
  and so gets the system's posix_spawn — iOS refuses it — instead of
  Nyxian's, which Nyxian puts in place with dyld interposing (dlsym does not
  see that). The Shell now calls Nyxian's own posix_spawn (through its
  `posix_spawn__ptr`), else `os.posix_spawn`; the error says which it used.
- The host's refusal report goes to Python's home as Nyxian sees it (inside
  LiveContainer NSHomeDirectory() is another folder).

## 1.49.0 — 2026-11-10

- The signing report showed python3's signature is fine and grants
  `process.spawn`, yet the host still refuses its spawns. When it refuses,
  the host now writes what it saw — python3's entitlements now, at most, and
  from its signature — to `opt/python/.nyxian-spawn.txt`, and Nyxian Shell
  prints it ("what Nyxian saw").
- Notices are shown one at a time: "Node.js is ready" and "Java is ready"
  arriving together could freeze Nyxian. A notice that arrives while another
  is open, or while a screen is appearing or going away, now waits.

## 1.48.0 — 2026-11-10

- Still investigating why Nyxian Shell cannot start `node`, `java` (any
  program): the host refuses python3's spawn request. Now:
  - the host says whether python3's process was unknown (ESRCH) or lacks
    the `process.spawn` entitlement (EPERM), and logs it;
  - each time a terminal opens Nyxian writes `opt/python/.nyxian-signing.txt`:
    the result of signing each launcher's NXT2 entitlements and how Nyxian
    sees python3, node and java (NXT2 blob valid/signed/cdhash, trust level,
    may start programs). The Shell prints it when a program cannot start.
- Preparing Python shows each step after "Installing pip…" (writing files,
  checking packages, installing python3), so a stall shows where it is.

## 1.47.0 — 2026-11-10

- `node` and `java` still could not start from Nyxian Shell ("Operation not
  permitted"). The Shell now hands a program only stdin, stdout and stderr
  instead of every descriptor python3 has open (Nyxian sends each one to the
  new process).
- When Nyxian does not start a program it now says why: posix_spawn returns
  a telling error (signature/entitlements refused, LiveProcess did not
  start, ended right away, too many processes, process group) instead of
  always EPERM, and the reason is logged as `PEProcess:spawn`. The Shell
  prints the error number and the reason.

## 1.46.1 — 2026-11-10

- Java runtime build: the check that miniJVM's library exports minijvm_main
  no longer fails on its own (nm's output is read from a file).

## 1.46.0 — 2026-11-10

- **java in Nyxian Shell** said "could not start (Operation not permitted)".
  miniJVM is now a library (`opt/java/lib/libminijvm.dylib`) loaded by a
  tiny `java` launcher, the same way `node` loads Node.js; the library is
  signed like NodeMobile.
- Programs the Shell starts get python3's file sandbox: python3 may now also
  read `opt/node` and `opt/java`. Only its launcher is signed again (fast,
  once), Python is not unpacked again.
- When Nyxian does not let `java` or `node` start, the Shell says to try
  Reinstall Java / Node.js.

## 1.45.1 — 2026-11-10

- Java for iOS now compiles: the iOS build of miniJVM leaves out sljit (its
  JIT code generator), which miniJVM does not use on iOS and which did not
  compile for iOS.

## 1.45.0 — 2026-11-10

Java and .jar files:
- **miniJVM** comes inside Nyxian: a Java virtual machine written in C that
  interprets bytecode (on iOS its JIT is off). It runs offline in the
  terminal, with the Java 8 language and miniJVM's class library — a subset
  of the JDK, without Swing or AWT windows. It is prepared in the background
  after Python and Node.js.
- **▶ / ⌘R on a .java file** compiles it (javac: janino-continue) and runs it;
  files it writes come back to the project. Java is colored
  (tree-sitter-java). New example: Java (miniJVM).
- **Nyxian Shell**: `java FILE.java`, `java -jar APP.jar` (Main-Class and
  Class-Path from the manifest), `java -cp DIR CLASS`, `javac -d DIR FILES`,
  and `jar` (c/t/x/u with f, m, e, v and -C) to make, list, extract and
  update jars.
- **A .jar in Files** (tap or hold it):
  - **Run (java -jar)** with miniJVM.
  - **Run in Browser (CheerpJ)**: the full Java 8, 11, 17 or 21, chosen from
    the jar's classes, with Swing windows, in Nyxian's browser. It needs the
    internet (CheerpJ loads from its CDN; free for personal use).
  - **Open Contents** makes NAME.jar.contents to edit MANIFEST, resources and
    classes; hold that folder › **Pack into NAME.jar** (the previous jar is
    kept as .bak).
- Python panel › **Java**, java HOME folder, Reinstall Java.

## 1.44.0 — 2026-11-10

JavaScript and Node.js (tanda B):
- **Node.js 18** (nodejs-mobile, the standard iOS build: V8 **without JIT**)
  comes inside Nyxian with **npm** and corepack. It is unpacked and signed
  once, in the background after Python (once per update).
- **▶ / ⌘R on a .js, .mjs or .cjs file** runs it with node from a copy of the
  project; files it makes come back to the project. Run with Arguments
  (⌥⌘R), Shell in This Project and Node.js Console in the editor's menu.
  JavaScript is colored (tree-sitter-javascript).
- **Python panel › Node.js**: Node.js Console (REPL), Install Package (npm
  install -g, so `require()` finds it from any script), Installed Packages,
  the **node NODE_MODULES** and node HOME folders, Reinstall Node.js.
- **Nyxian Shell**: `node`, `npm`, `npx` (commands already installed),
  commands in `node_modules/.bin` and npm's global bin; any script with
  `#!` runs with its interpreter (node, python, sh); `sh FILE`, `source
  FILE` / `. FILE` with `$1 $2…`; `sh -c '…'`.
- Local servers printed as "listening at", "Local:", "Servidor en"… open in
  Nyxian's browser. Two examples: JavaScript (Node.js) and Servidor web.
- Limits (iOS): no JIT; `child_process` cannot start programs, so npm runs
  with `--ignore-scripts`; packages with native code (`.node`) do not load.

## 1.43.0 — 2026-11-10

- **Landscape**: console, shell, Python console and every other window now
  widen when you turn the iPhone or iPad sideways (title bar included); the
  windows are laid out again whenever the screen size or safe area changes.
- **iPhone key bar**: the top row of terminal keys scrolls sideways again,
  even when the slide starts on a key, so paste and the rest are reachable.
- **Your signing certificate comes with the private IPA**: the `-cert.ipa`
  in the private `ipa` release carries it, and Nyxian installs it on its
  own after a reinstall; if it doesn't match the app's profile, Nyxian asks
  for one as before. The public build never contains it.
- **No welcome screen** ("Welcome to Nyxian": Development,
  MobileDevelopmentKit…) after installing. Recovery › Settings › **Show
  welcome screen** brings it back, like the TeamWin boot splash.
- **turtle works**: `import turtle` draws in memory (iOS has no Tk window)
  and `done()`, `mainloop()`, `exitonclick()` or the end of the script shows
  the drawing as PNG, saved in `figures/`. New example: Tortuga (turtle).

## 1.42.0 — 2026-11-10

Python, like Python3IDE's main panel (tanda A):
- **Python panel** (tap **</>** on the project list; long press for the old
  menu): Python Console, **Modules** (packages, pip), Install Package,
  **Examples and Tutorials**, **Open Notebook (.ipynb)**, **Shell** in your
  home `$` or in Python HOME `$`, **ARGS** (every script's arguments: edit,
  clear), **Browser**, the **folders** Python and the compiler use (python
  HOME, SITE-PACKAGES, STDLIB, home, the iOS SDK as clang/swift SYSROOT,
  Projects), **About This Fork**, **What's New** and Reinstall Python.
- **Examples and Tutorials**: 12 ready Python projects with comments in
  Spanish — first steps, NumPy, pandas, matplotlib, SciPy, scikit-learn,
  notebook cells, the debugger, pytest, arguments and files, a Flask web
  page, Nyxian Shell. Picking one creates the project and opens its file.
- **Jupyter notebooks**: an `.ipynb` (in a project, or picked from Files)
  shows its cells with the outputs and plots it was saved with; **Run as
  Cells** turns it into a `.py` of `# %%` cells (markdown as comments) to run
  with ⌘↩; **Save as Notebook (.ipynb)** (edit/⋯ menu of a `.py`) writes it
  back, with the outputs and figures the cell console recorded.
- **Browser** inside Nyxian: opens by itself when Flask, Django or uvicorn
  say where they listen, and for `webbrowser.open()`; address bar,
  localhost:5000/8000 shortcuts, Safari, share; retries while a local server
  starts. **Flask and Django come bundled.**
- **About This Fork**: version, GitHub, builds, report a problem, your
  private backups, the original Nyxian, What's New (this list, inside the
  app) and sharing the kernel log.
- New Python projects show up in the Python section right away.

## 1.41.0 — 2026-11-09

- **Python is signed once, not every time it opens.** The date kept for
  each signed package binary was the one from *before* signing (a value the
  file URL had cached), so every start (Python console, Shell, cells, pip)
  found numpy, scipy, pandas… "changed" and signed them all again. Now the
  real date after signing is kept.
- Unchanged `site-packages` is not even scanned: a stamp of the folder says
  whether pip changed something since the last signing.
- **Prepared in the background when Nyxian opens**: unpacking/signing (only
  after a Nyxian update that brings a new runtime, or new packages) starts
  by itself a moment after the project list shows ("Preparing Python in the
  background…" / "Python is ready"); a window opened meanwhile shows its
  progress and waits for it instead of doing the work twice.
- The runtime is recognised by its checksum (written by CI), so a Nyxian
  update that brings the same Python no longer unpacks and signs it again.
  This update itself prepares Python one last time.

## 1.40.0 — 2026-11-09

Nyxian keeps building and running even if emexLabs' sites or GitHub
repositories go away:
- **LLVM-On-iOS is part of the fork** (it was a submodule of
  emexlab/LLVM-On-iOS; the same commit, `tools/fork/llvm-on-ios.commit`, so
  the toolchain cache stays valid). CI no longer fetches submodules
  (libroot and TrollStore are not used by the build).
- **Private backup repository** (default `doctoralvarez/nyxian-sdk`, secret
  `SDK_REPO_TOKEN`; `tools/fork/backup_asset.sh`): CI saves there, once per
  version, the built LLVM/Swift toolchain (5 hours to rebuild), the Python
  runtime and every build's IPA (artifacts expire after 90 days). When
  GitHub's cache is gone, CI takes them back from there before building
  anything.
- **Backups workflow** (weekly and by hand): a git bundle of the whole fork,
  of emexlab/Nyxian and emexlab/LLVM-On-iOS while they are reachable,
  emexLabs' public files (root CA key, TrustStore, OTA list) and the iOS
  wheels.
- **The app**: the emexLabs root CA key ships inside the app (CI puts it in
  `Shared/Backup`); the SDK zip and that key can be dropped into Files › On
  My iPhone/iPad › Nyxian and are used without any download.
- "Check upstream" ends fine (with a warning) when emexlab/Nyxian cannot be
  reached.

## 1.39.0 — 2026-11-09

- **Nyxian Shell** (</> › Shell, or ⋯ › Shell in This Project in a `.py`):
  a shell written in Python for Nyxian's terminal (iOS has no `/bin/sh`).
  Built-in `ls -la`, `cd`, `pwd`, `cat`, `head`/`tail`, `wc`, `grep -inrvlc`,
  `find -name -type`, `tree`, `sort`, `mkdir -p`, `rm -r`, `cp -r`, `mv`,
  `touch`, `echo`, `env`, `export`, `which`, `history`, `clear`, `help`;
  pipes `|`, redirection `> >> < 2> 2>&1`, `;` `&&` `||`, `$VARIABLES`,
  `~`, `*.globs`, quotes. Programs (`python3 file.py`, `pip …`, your command
  line tools) run as processes of their own joined by real pipes, with job
  control: **^Z** stops the program in front, `jobs`, `fg`, `bg`,
  `kill [-9] %n`, `cmd &`. In a project it works in its run copy; new files
  come back when it closes. python3 may now start processes (signed once
  more on its next start).
- **Python debugger** (⌥⌘D, or Debug in the edit/⋯ menu): runs the script
  and stops at the breakpoints set with ⌘\ (no Swift debugger needed); the
  stop line turns green in the editor and Show Variables (⌥⌘V) shows that
  frame's variables. In the terminal: `c` continue, `n` next, `s` step into,
  `r` return, `p`/`pp` expression, `l` list, `w` where, `u`/`d`, `b`,
  `locals`, `q`. An error that ends the script stops there too.
- **Quicker SwiftUI previews**: a preview first compiles only the Swift files
  the previewed file needs (the files that declare the types and functions it
  names, their extensions, and so on); if that build misses something, the
  whole project is built and that project is always previewed whole from
  then on.

## 1.38.0 — 2026-11-09

- **Two-finger selection in the file list**: slide two fingers down the
  files and folders of a project (as in Files or Mail) to select several at
  once; selection mode starts by itself and shows iOS's selection circles
  (Delete, Select All, Copy, Share as before). On iPad, Shift-click and
  ⌘-click with a trackpad or mouse also work.
- **Cell outputs, like a notebook** (⌥⌘O, or ⋯ › Cell Outputs in a `.py`):
  every cell run with ⌘↩ shows under the previous one — `In [n]`, its code,
  its output (errors in red) and the figures it made (tap one for Quick
  Look). Leave the sheet half open next to the code: while it is open the
  console window stays behind the editor and plots don't pop up.
- **Processes ↔ profiler**: Processes keeps the last minute of CPU and
  memory of every process (small CPU line in each row) and "Activity (CPU
  and Memory)…" shows it as live graphs; the profiler of a running app has
  "All Processes".

## 1.37.0 — 2026-11-09

- **Per-program permissions** (Settings → Management → Permissions, or
  Processes → a process → Permissions…): for an installed app, Python
  (python3) or any executable:
  - **Files**: *Nyxian default* (as the file system sandbox setting says),
    *Only what it declares* (its container and the folders its entitlements
    ask for, even with the sandbox off) or *All of Nyxian* (even with the
    sandbox on), plus extra **read-only** and **read-write** folders.
    Enforced by iOS's sandbox extensions the kernel hands the program.
  - **Network**: on/off. Off: IPv4/IPv6 `socket()`/`connect()` fail with
    "Operation not permitted" (local sockets keep working). A guard in the
    program's libc calls set when it starts, not a firewall.
  - Applied when the program starts; programs it starts follow it. "Restart
    It Now" ends it so the next start uses them. The kernel log notes them.

## 1.36.0 — 2026-11-09

- **Processes** (Settings → Management → Processes): every process of
  Nyxian's kernel with its PID, parent, group, state (running, stopped,
  zombie), CPU, memory, threads and run time, updated every second; search,
  sort by PID/CPU/memory/name, pause updates. Tap one to stop (SIGSTOP),
  continue, interrupt, terminate or kill it (swipe: Stop/Continue, Kill);
  PID 1 (launchd) asks first.
- **Kernel Log** (Management → Kernel Log (kmsg)): what the kernel logs, of
  this launch (live, follows the end) or of the previous one (to see why it
  crashed); filter lines, errors in red, copy, share as a file.
- **Job control** in terminal windows: ^Z stops the program
  (`[1]+ Stopped`) and the window takes commands: `fg` continues it here,
  `bg` in the background (its output still shows), `jobs`, `kill [-9]`,
  `exit`, `help`; ^Z stops a job in the background again. A program stopped
  or continued from Processes is noticed too.

## 1.35.0 — 2026-11-09

- **Real terminal line discipline** (canonical mode, as on macOS/Linux): a
  program that reads lines (C `scanf`/`fgets`, Swift `readLine()`, Python
  `sys.stdin.readline()`, pip's "Proceed (Y/n)?") now **shows what you type**
  and lets you edit it before Enter: ⌫ erases a character (a whole ñ/á/€),
  ^W a word, ^U the line, ^R shows it again, ^V types the next key as it is.
  **^D on an empty line ends the input** (`read()` returns 0, `EOFError` in
  Python); with text, it hands it over without Enter. ^C/^Z/^\ show as ^C…
  and drop the half-typed line.
- Programs that read keys one by one turn it off as usual (`tcsetattr`,
  raw mode); Nyxian's Python REPL and `input()` do so, so they behave as
  before. Without canonical mode nothing changed (^U still kills).
- CI tests the line discipline (30 cases) and the Python terminal now starts
  in canonical mode, as in the app.

## 1.34.0 — 2026-11-09

- **Variable inspector** (⌥⌘V, Show Variables): the variables of the
  project's cell console — name, type, size/shape, dtype and value — updated
  after every cell; tap one to see it whole (DataFrames and arrays keep their
  columns and scroll both ways; share the text). The sheet can stay half open
  next to the code.
- **Python linter**: pyflakes (bundled) marks unused imports and variables,
  misspelled or undefined names, `return` outside a function… while you type
  (undefined names in red, the rest in orange).
- **Run Tests** (⌘U): pytest (bundled; unittest otherwise) on a `test_*.py`
  file or on the whole project, in a terminal; each failed test marks its line
  in the editor and a notice gives the count.
- **Run with Arguments** (⌥⌘R): arguments as in a shell, remembered per file
  (⌘R / ▶ use them too, shown in the window title); "Add a File of the
  Project…" puts a project file's path in them.

## 1.33.1 — 2026-11-09

- **Crash with a template named "ObservableObject"**: the class inherited from
  itself (`final class ObservableObject: ObservableObject`) and the Swift
  compiler, which checks the code inside Nyxian, crashed — and again at every
  launch, as the tab reopened. Now:
  - templates named like a system type get a suffix (`ObservableObjectModel`);
  - a type that inherits from itself is found before the compiler is asked,
    and marked on its line, in every file of the project;
  - if Nyxian ever closes while checking a project, live checking of that
    project is paused for the next session (building still shows errors).

## 1.33.0 — 2026-11-09

- **Your own copy of the iOS SDK as the bootstrap's backup**: after two failed
  tries at nyxian.app, Nyxian downloads `iPhoneOS27.0.sdk.zip` from the
  "ios-sdk" release of your (private) GitHub repository — Settings ›
  Customization › **SDK Backup** (owner/repo, default
  `doctoralvarez/nyxian-sdk`) and **GitHub Token** (read access to it).
- **iOS SDK backup** workflow (`.github/workflows/ios-sdk.yml`, run by hand):
  takes the SDK from GitHub's Xcode 27 runner (27.0 when installed), zips it
  like nyxian.app's and uploads it to that private release; it refuses a
  public repository (the SDK is Apple's).
- Downloads can carry headers (a token) and a number of attempts; the token
  is dropped when GitHub sends the file to another host.

## 1.32.1 — 2026-11-08

- **Bootstrap downloads that survive a bad connection** (the iOS SDK after a
  fresh install): up to 6 attempts with pauses, each one resuming where the
  last stopped instead of starting over, waiting while the network is gone,
  and only an HTTP 2xx answer counts. The error now says why it failed.
- **A failed bootstrap no longer deletes everything**: the steps already done
  stay, and the failed step is tried again by itself after 30 s (5 times).
  Before, a failure reset the bootstrap to zero and builds waited forever for
  it — likely the cause of ▶ hanging the first time after reinstalling.

## 1.32.0 — 2026-11-08

- **Rename Symbol (⌃⌘E) by meaning in Swift**: every match of the name in the
  project is checked with the compiler, and only the references to the very
  symbol under the caret are renamed — another symbol with the same name, a
  comment or a string stays as it is (the dialog says how many; "Rename Every
  Match" is still there). C, Objective-C and Python keep the whole-word rename.
- **Format Document (⌃I)** for Swift: the file's own indentation (spaces or
  tabs), SwiftUI modifier chains one level in, `case` aligned with `switch`,
  spaces in `if(`, `){`, `}else`, `else{` and after commas, no trailing
  spaces, at most one blank line in a row; strings and comments untouched.
  Python files: trailing spaces, tabs in indentation and blank-line runs.
  Tested by CI.
- **New › From Template**: SwiftUI View, List and Detail, Observable Model
  (ObservableObject), Codable Model (JSON load/save), Python Script, Python
  Notebook (# %% cells), Python Module.
- **Live SwiftUI preview**: after ⌥⌘P, saving the file (⌘S) builds and shows
  the preview again by itself; ⇧⌥⌘P stops it.

## 1.31.0 — 2026-11-08

- **Python comes with the science pack installed**: numpy, scipy, pandas,
  matplotlib and scikit-learn (with their dependencies) are part of the
  runtime inside the app — nothing to download after installing or
  reinstalling Nyxian. On an update they join the packages you already have,
  once, never over a version you installed yourself, and not again after you
  uninstall one.
- **Faster first imports**: the standard library and the bundled packages
  ship compiled to bytecode (by CI, CPython 3.14, unchecked-hash .pyc), so the
  device does not compile them the first time; `PYTHONPYCACHEPREFIX` is gone.
- Bundled binaries are signed once while unpacking, not again afterwards.

## 1.30.0 — 2026-11-08

- **scipy and scikit-learn for Python on iOS**: pip also looks in Flet's index
  of mobile wheels (`pypi.flet.dev`, which has scipy 1.18 built for iOS and
  CPython 3.14 — with a Fortran compiler and Accelerate), and the fork's
  "iOS wheels" CI copies those wheels onto its own release so Nyxian does not
  depend on that site.
- **Install Science Pack** (Packages › +): numpy, scipy, pandas, matplotlib and
  scikit-learn in one go.

## 1.29.0 — 2026-11-08

- **Python cells, like a notebook**: in a `.py` file, `# %%` lines split it
  into cells. **Run Cell** (⌘↩, the ▶︎□ key, or the edit menu) runs the cell
  the caret is in — or the selection — in the project's **cell console**, a
  Python console that stays open: variables, imports and data stay from one
  cell to the next; the caret goes on to the next cell. **Run File in
  Console** (⇧⌘↩) runs the whole file there. Plots open as with `plt.show()`.
- **Python packages** (`</>` › Packages…): what is installed, with version and
  summary, search; swipe (or tap) to upgrade or uninstall; + installs a
  package or a requirements.txt. A `requirements*.txt` open in the editor
  has **Install with pip** in its edit menu.
- **iOS wheels CI**: one run builds several packages (pandas, scipy…),
  skips those that already have an iOS wheel for CPython 3.14, and goes on
  when one fails.

## 1.28.0 — 2026-11-08

- **Faster Swift builds** (as fast as Nyxian's own again): the cross-import
  overlays are loaded only for projects whose code uses one (SceneView,
  SpriteView, Map, VideoPlayer…), and line-table debug info is made only with
  the debugger on. The debugger is now **off by default** (Settings ›
  Customization › Debugger); setting a breakpoint with it off says so. Turning
  it on or off rebuilds the project once.
- **Cancel** (top left, red) while a project builds: the screen is yours at
  once, the build stops before its next stage, nothing is installed or run,
  and what was already compiled is kept for the next build.

## 1.27.0 — 2026-11-08

- **`plt.show()` shows the figures**: Nyxian's matplotlib backend
  (`nyxian_mplbackend`) saves the open figures as PNG in `figures/` and the
  terminal opens them in a preview right away (swipe between several); in
  the console as well as in scripts. The PNGs come into the project when the
  run ends.
- **Python completion with jedi**: suggestions of modules, functions and
  attributes — after `np.`, `os.`… too — with the signature and the first
  line of the documentation. jedi and parso ship inside the runtime
  (`lib/nyxian`, apart from pip's packages) and run in a python3 without a
  window (`nyxian_jedi`).
- **Errors marked in the editor**: syntax errors and warnings of `.py` files
  are marked on their line while you type (from Python's own compiler), and
  when a run ends with an error its line is marked (and, on iPad, the file
  opens there). The mark goes when you edit the file.

## 1.26.0 — 2026-11-08

- **Plots and other files from Python scripts come into the project by
  themselves** when a run ends (listed in the terminal: "copied to the
  project: seno.png …"); a file the script writes again (a new plot) replaces
  the old copy. `.py` files are never overwritten.
- **Preview of pictures and documents**: tapping a PNG/JPG/PDF/SVG/video…
  in the file list opens Quick Look (share, save to Photos, mark up) instead
  of the text editor.
- "Copy Python Output to Project" is also in the editor's ⋯ menu on iPhone.

## 1.25.0 — 2026-11-08

- **Landscape**: iPhone now turns to landscape too (iPad already did).
  Settings › Customization › **Orientation**: Automatic, Portrait or
  Landscape — Landscape keeps Nyxian in landscape on iPhone, whose system
  lock only locks portrait. On iPad the system rotation lock keeps the
  current orientation.
- **pip / Python launch**: new binary modules of installed packages are
  signed file by file with the progress saved, and a file Nyxian was signing
  when it closed is skipped from then on — a binary that makes signing fail
  can no longer make every Python launch fail. pip starts once its prompt has
  gone, and the progress alert is never presented from another alert.
- **Packages survive Nyxian updates**: unpacking the runtime again (every
  update) used to delete `site-packages`; it is now kept and its binaries are
  signed again.

## 1.24.0 — 2026-11-08

- **"Python" project template** (New Project › Python, suggested name
  "Pythons"): a project of Python scripts — no app to build. It starts with
  `main.py`; add more with New › File (`name.py`). It has its own **Python**
  section in the project list. ▶ / ⌘R (iPad) and Run (iPhone) run the `.py`
  on screen (else `main.py`) instead of building. Made as a command line tool
  project without sources plus a marker (`Config/.nyxian-python`).

## 1.23.0 — 2026-11-08

- **Projects in Apple's Files app**: `UIFileSharingEnabled` and
  `LSSupportsOpeningDocumentsInPlace` on. Files › On My iPhone/iPad › Nyxian ›
  Projects. Project folders are named by UUID: **Project Names.txt** (next to
  Projects) says which is which, and **Show in Files** in a project's menu
  opens Files right at its folder.
- **Running a .py file** from the editor: the project is copied to its run
  folder in the background (files compared by size/date and copied without
  reading them into memory; build folders and files over 100 MB left out),
  the editor's keyboard is closed first and the progress alert is shown from
  the top screen.
- **pip at the first try**: pip runs through `nyxian_pip`, which says at once
  that it started, shows "still working (N s)" when pip prints nothing for a
  while, and after 3 silent minutes prints where pip is waiting. The Python
  console compiles pip once in the background, so the first install does not
  spend minutes on it.
- **Editor bar on iPhone**: tab, undo/redo, ▶ (Python) and hide keyboard stay;
  fix, breakpoint, symbols and find go into a ⋯ menu (hide keyboard was cut
  off).

## 1.22.0 — 2026-11-08

- **matplotlib for Python on iOS**: there is no matplotlib wheel for
  CPython 3.14 on iOS on PyPI or BeeWare's index, so this fork builds it:
  `.github/workflows/ios-wheels.yml` (cibuildwheel, `--platform ios`)
  publishes matplotlib 3.11.2 on the **ios-wheels** release, and Nyxian's pip
  looks there (`PIP_FIND_LINKS`). Its dependencies come from BeeWare's index
  (kiwisolver, contourpy) and PyPI (pillow, numpy and pure-Python ones).
- **Binary packages load** (numpy, matplotlib, pillow…): wheels for iOS link
  `@rpath/Python.framework/Python`; libpython now has that install name and
  an rpath to `Frameworks/`, where Nyxian links `Python.framework/Python` to
  it. The runtime changes, so Python is unpacked again on first use:
  packages installed before have to be installed again.
- **Key bar**: symbol keys have one width (paste was very wide on iPhone),
  the fixed keys don't stretch, and the bar has a fixed height (it sometimes
  came back with none and did not show).

## 1.21.8 — 2026-11-08

- **Pasting code into the Python console**: the console asks the terminal to
  mark pastes (bracketed paste), so a pasted block arrives whole. It is
  cleaned — line ends of any kind (CR LF included), non-breaking and other
  look-alike spaces from web pages and chats, zero-width characters, curly
  quotes, tabs in the indentation, indentation common to all lines — shown
  with `... `, and run statement by statement, like Python 3.13's REPL: blank
  lines inside a `def` and code right after a block work, and the values of
  expressions are shown. A one-line paste is inserted for editing. The key
  bar's paste key works the same way.
- **Python font**: 24 pt on iPad, 18 on iPhone by default (sizes saved
  earlier are not kept).

## 1.21.7 — 2026-11-08

- pip no longer warns "The script … is installed in …/opt/python/bin which is
  not on PATH": that folder is now on `PATH` in Python windows (with and
  without `/private` in front, since pip compares the paths as text).

## 1.21.6 — 2026-11-08

- **pip install works**: pip also writes command scripts to `opt/python/bin`
  (and data to `share/`, `include/`), where python3 was not allowed to write
  ("Operation not permitted: …/opt/python/bin/idna"). python3 may now write
  all of `opt/python`. Python is unpacked and signed once more on the first
  launch after updating.

## 1.21.5 — 2026-11-08

- **Python Console closes with Ctrl-D / `exit()`** (the window used to stay
  open showing "process exited"). Other terminal windows say how to close
  them: any key, or the new ✕.
- **Key bar, much fuller and scrollable sideways**: esc, tab, ⏎, ^C, ^D ·
  ← ↓ ↑ →, home, end · paste, clear, page up/down, A−/A+ (font size) ·
  ^A ^E ^K ^W ^Z ^\ · `( ) [ ] { } < > = + - * / \ | _ : ; ' " # ~ ` ! ? @ $ % & ^ .`
  Fixed on the right: hide keyboard and a red **✕ that closes the window**.
- **Bigger font in Python windows**: 30 pt on iPad, 22 on iPhone (a bit more
  than twice before). Change it in Settings → Customization → **Python Font
  Size**, or with A−/A+ in the key bar (saved).
- Python line editor: ← → move the cursor inside the line, home/end and
  Ctrl-A/Ctrl-E jump, Ctrl-K erases to the end, Ctrl-W erases a word,
  Ctrl-L clears the screen.

## 1.21.4 — 2026-11-08

- **Python Console: blocks of several lines** — after a line ending in `:`
  (`for`, `if`, `def`…) the next line starts already indented; an empty Enter
  ends the block; ⌫ on the indentation removes a whole level. Pasted blocks
  keep their own indentation. Curly quotes from the keyboard become straight.
- **Terminal above the keyboard**: every Nyxian terminal now ends where the
  keyboard (and its key bar) starts, so the line being typed is visible and
  older output can be scrolled. Before, the terminal ran behind the keyboard.
- **ñ, accents, ¿ ¡ in terminals**: the terminal stripped the 8th bit of each
  byte (ISTRIP), which mangled every non-ASCII character. Now off.

## 1.21.3 — 2026-11-07

- **Python Console: Enter runs the line** — robust terminal I/O:
  `sys.stdout`/`sys.stderr` write straight to Nyxian's terminal, the REPL
  writes results and errors itself and flushes after every line, Enter
  accepts CR, LF or CR LF.
- **⏎ key** in the key bar above the keyboard (sends Return), as a second way
  to enter a line.
- **Python Keyboard Test** (menu `</>`): shows the code of every key Python
  receives — to find a key that seems to do nothing.
- **Ctrl-\\** in a Python terminal prints where Python is stuck (faulthandler).
- CI runs the REPL in a pseudo terminal configured like Nyxian's, with
  Python 3.14 (`tools/fork/test_python_terminal.py`).

## 1.21.2 — 2026-11-07

- **Python installs again (and on the first try)**: the installing service
  can refuse the launcher's first signature — a second full install used to
  work because it signed everything again. 1.21.0 retried with the same
  signature, so every retry failed. Now the launcher is signed last, from a
  pristine copy, and signed again from that copy before each retry.

## 1.21.1 — 2026-11-07

- Build fix for 1.21.0 (string literal delimiters).

## 1.21.0 — 2026-11-07

- **Python Console that answers**: Nyxian's terminal passes keys raw (no echo,
  no line editing), so the built-in Python REPL showed nothing. The console now
  runs Nyxian's REPL (`nyxian_repl`): what you type is shown, ⌫ deletes, ↑↓
  history, Tab indents, Ctrl-C interrupts, Ctrl-D / `exit()` quits. `input()` in
  scripts echoes too (`sitecustomize`).
- **Python installs on the first try**: installing the launcher is retried up
  to 5 times (the first request after launch could miss the 2-second answer).
- **New key bar above the keyboard** in every Nyxian terminal: esc, tab,
  Ctrl-C, Ctrl-D, arrows and a button that **closes the keyboard** (SwiftTerm's
  button switched to its own key panel instead).

## 1.20.1 — 2026-11-07

- **Python: "cannot load libpython … blocked by sandbox" fixed.** With
  Nyxian's Filesystem Sandbox (on by default) a utility only reaches the paths
  its NXT2 entitlements list, and the python3 launcher was signed without any.
  It now gets read access to `<rootfs>/opt/python` and read-write to
  site-packages (pip) and `<rootfs>/var/mobile` (home, run folders). The
  runtime is signed again automatically on the next Python start.

## 1.20.0 — 2026-11-07

- **Python packages with native code**: pip also searches BeeWare's index of
  iOS builds (`pypi.anaconda.org/beeware/simple`, the one Briefcase uses), so
  numpy, Pillow and others install when an iOS build exists; every new binary
  module pip writes to site-packages is signed before the next Python run.
- **matplotlib**: `MPLBACKEND=Agg`, so `plt.savefig("plot.png")` works.
  **Copy Python Output to Project** (⇧⌘R, or the edit menu of a `.py`) brings
  the files a script created (plots, CSV…) into the project — scripts run in a
  copy of the project inside Nyxian's rootfs.
- New `.py` files start with a `#` header.
- CI: the Python runtime is the real one again (1.19.x packed the whole
  checkout by mistake — 443 MB IPA); the zip size is checked.

## 1.19.2 — 2026-11-07

- Build fix for 1.19 (terminal session initializer).

## 1.19.1 — 2026-11-07

- Python files get **syntax colors** (tree-sitter-python 0.23.6).
- CI: the Python packing script finds the standard library, `lib-dynload` and
  libpython inside BeeWare's support package instead of assuming paths.

## 1.19.0 — 2026-11-07

- **Python 3.14** (CPython for iOS, the official PEP 730 build packaged by
  BeeWare; the CI packs it as `Shared/python-ios.zip`, cached):
  - Projects screen > **</> menu**: *Python Console* (the `>>>` REPL in a
    terminal window), *Install Package (pip)…*, *Reinstall Python Runtime*.
  - In the editor, a `.py` file runs with **⌘R** or the play button: its
    project is copied to Nyxian's rootfs (where utilities may read) and the
    script runs there in a terminal window.
  - First use unpacks the runtime into `<rootfs>/opt/python`, signs every
    binary with your certificate, and installs **pip** from ensurepip's wheel.
    Pure-Python packages install from PyPI; packages with native code (numpy,
    pandas…) need iOS builds — next phase.
  - Word completion knows Python keywords and builtins.
- Terminal windows accept arguments, environment, working directory and
  a title (`NXWindowSessionTerminal`).

## 1.18.1 — 2026-11-07

- Framework + SwiftUI overlays back on now that `@State` is fixed:
  `SceneView` (`_SceneKit_SwiftUI`), `SpriteView` (`_SpriteKit_SwiftUI`), `Map`,
  `VideoPlayer`, StoreKit views, `SignInWithAppleButton`, `PhotosPicker`… —
  `-enable-cross-import-overlays` as in Xcode, plus an explicit import of the
  overlays the code uses when the SDK has them.

## 1.18.0 — 2026-11-07

- **@State works with the iOS 27 SDK**: that SDK declares `@State` as a macro
  in SwiftUICore (`SwiftUIMacros.StateMacro`) alongside the `State` property
  wrapper; the macro wins name lookup and its plugin
  (`libSwiftUIMacros.dylib`) only ships inside Xcode — the same failure
  Command Line Tools builds on the Mac have. On launch, Nyxian renames that
  macro once in its own copy of the SDK (SwiftUI / SwiftUICore interfaces) and
  clears the cached SwiftUI modules, so `@State` is the property wrapper again
  (what SDK 26.5 and earlier had). Your code does not change.
- The overlay experiments of 1.17.0–1.17.3 were not the cause; Nyxian stops
  at the first failing file, which is why this only surfaced now.

## 1.17.4 — 2026-11-07

- **@State fixed for real**: the framework + SwiftUI overlays of the iOS 27
  SDK themselves (`_SpriteKit_SwiftUI`, `_SceneKit_SwiftUI`, …) turn `@State`
  into a macro that needs Xcode's `SwiftUIMacros` plugin. 1.17.3 still loaded
  them when the code mentioned `SpriteView` / `SceneView`. Nyxian no longer
  loads any overlay (as up to 1.16). Use `SKView` / `SCNView` in a
  `UIViewRepresentable` instead of `SpriteView`.

## 1.17.3 — 2026-11-07

- **Fix for 1.17.0**: turning on every cross-import overlay broke `@State`
  ("external macro implementation type 'SwiftUIMacros.StateMacro' could not be
  found"): an iOS 27 SDK overlay makes `@State` a macro whose plugin only ships
  with Xcode. The global flag is gone; Nyxian now imports only the overlays the
  project's code uses, when the SDK has them: `SpriteView` → `_SpriteKit_SwiftUI`,
  `SceneView` → `_SceneKit_SwiftUI`, `Map`/`Marker` → `_MapKit_SwiftUI`,
  `VideoPlayer` → `_AVKit_SwiftUI`, StoreKit views, `SignInWithAppleButton`,
  `quickLookPreview`, `PhotosPicker`.

## 1.17.2 — 2026-11-07

- `Package.swift` (and `Package@swift-*.swift`, `.swiftpm/`, `.build/`) inside
  a project is no longer compiled as app code. It only describes a Swift
  package and imports `PackageDescription`, which apps do not have ("no such
  module 'PackageDescription'"). The file stays in the project, so exporting
  or pushing it keeps working.

## 1.17.1 — 2026-11-07

- Build fix for 1.17.0 (debugger nullability).

## 1.17.0 — 2026-11-07

- **Debugger** (attached to every Run and Preview; Customization > Debugger):
  - **Pause / Continue** (button left of the profiler pill, or ⌃⌘Y): every
    thread with its backtrace — app frames with function names (Swift
    demangled) and file:line; tap a frame to open it.
  - **Breakpoints**: ⌘\ or the breakpoint button in the editor toolbar
    toggles one on the caret's line (tinted blue). Up to 6 at a time — they use
    the CPU's hardware breakpoint registers (iOS does not allow patching app
    code). When one is hit the app stops, the line turns green and the stop
    sheet opens; Continue goes on.
  - Swift runtime errors (traps) stop in the debugger too; Continue then lets
    the app crash as before.
  - Variables are not shown (that needs a full LLDB).
- Builds now carry line tables (`-gline-tables-only`), so the first build of
  each project recompiles everything once.
- **Cross-import overlays on**: `SpriteView`, `SceneView` and the other
  framework + SwiftUI overlays are found (Swift flag
  `-enable-cross-import-overlays`, added to every project).

## 1.16.0 — 2026-11-07

- **Git**: ⋯ > GitHub > **Branches…** (list, create from the current state,
  switch — needs no unpushed changes) and **History** (commits of the branch;
  tap one for its files with +/− and the patch). In *Commit and Push…* swipe a
  file to **Discard** it (back to the last sync; new files are deleted).
- **Export assistant**: Export (iPad archive button, iPhone ⋯ > Export) first
  shows version and build number (with "+1"), and checks: bundle identifier,
  app icon, and permissions the code uses without a usage description (one tap
  adds it), background tasks. Then it builds the .ipa (not signed for
  distribution — sign it externally).
- **Profiler**: a pill over the console (iPad) and in the iPhone Console
  window shows CPU, memory and threads of the running app every second; tap it
  for the last minute as graphs.
- **Metal shaders**: every `.metal` file is copied into the app and joined as
  `NyxianShaders.metal`; ⋯ > **Add Metal Helper** writes
  `MetalLibrary+App.swift` (`device.makeAppLibrary()`: Xcode's compiled
  library, or the sources compiled on the device) and a sample `Shaders.metal`.
- **SwiftUI Preview** (⌥⌘P or the edit menu in a Swift file): builds a copy of
  the project whose app shows only the chosen `#Preview` / `PreviewProvider`
  (`@Previewable` supported) and runs it as "<App> Preview". It is a full
  build, not a live canvas.

## 1.15.0 — 2026-11-07

- **Jump to Definition** now also in Swift files, with **⌃⌘J** (and the edit
  menu as before). SDK symbols say which module defines them.
- **Find References** (**⇧⌃⌘F**, or the edit menu): every whole-word match in
  the project's files of the same language; in Swift each match is checked by
  the compiler (same symbol, not only the same name). C/Objective-C results
  are text matches.

## 1.14.1 — 2026-11-07

- Build fix for 1.14.0 (console view initializer).

## 1.14.0 — 2026-11-07

- **Document Symbols** (⌃6, or the list button in the editor toolbar):
  functions, types, properties, enum cases and `MARK` sections of the file
  (Swift, C, C++, Objective-C), filterable; tap to jump.
- **Recent tabs** (iPad): ⌃⇥ goes to the previously used tab (again to come
  back), ⌃⇧⇥ to the least recently used one.
- **Faster Swift rebuilds**: when no Swift file changed since the last build
  (and the flags are the same), the Swift compiler is skipped and only the
  link runs. Any Swift change still recompiles all Swift files.
- **iPhone console**: the app's `print()` output goes to a **Console** window
  (project ⋯ menu > Console) that lives next to the app in the window
  switcher — no new edge gestures.
- **GitHub: review before pushing**: *Commit and Push…* first lists the files
  modified / added / deleted since the last sync with +/− line counts; tap a
  file for its line diff, then *Commit…*.
- Code folding is not included: the editor engine (Runestone) cannot hide
  lines.

## 1.13.0 — 2026-11-07

- **App icons**: importing a `.swiftpm` turns its `AppIcon` into a real icon
  (loose PNGs + `CFBundleIcons`, no asset catalog compiler needed);
  long-press a project > **Set App Icon…** for any project; the project list
  shows the icon; exporting writes `AppIcon.appiconset` and
  `appIcon: .asset("AppIcon")`.
- **Permissions**: `capabilities` with a `purposeString` (camera, photos,
  location, microphone, contacts, calendars, Face ID, Bluetooth…) become
  Info.plist usage descriptions on import, and go back to `capabilities` on
  export (the original block is reused when the project came from a package).
- **Update from .swiftpm…** (long-press a project): re-imports a package into
  the existing project, replacing its Swift files.

## 1.12.0 — 2026-11-07

- **No TeamWin splash on launch**: normal launches show a plain background
  while the IDE loads. Recovery > Settings > *Show TeamWin boot splash* brings
  the image back; verbose boot still shows its console.
- **Faster launch**: when booting the bundled IDE with a TrustStore already
  installed, the TrustStore check runs in the background instead of holding
  the launch for up to 4 seconds. The 1-second volume-button window stays, as
  it is the way into Recovery.

## 1.11.2 — 2026-11-07

- **.swiftpm export fix**: Swift Playgrounds rejected the manifest
  ("PlaceholderIcon has no member 'gear'"). The default icon is now `.leaf`.
- Imported `.swiftpm` apps keep their original manifest in
  `Config/SwiftPlaygrounds-Package.swift.txt`; exporting them back reuses its
  placeholder icon and accent color. (Projects imported before 1.11.2 use the
  defaults.)

## 1.11.1 — 2026-11-07

- **Link fix** for apps whose display name differs from the executable name
  (typical of imported `.swiftpm` apps, e.g. "ZCS Explorer" / `ZCSExplorer`):
  the linker wrote into `Payload/<display name>.app`, but the builder only
  creates `Payload/<executable>.app` ("failed to open … No such file or
  directory"). `-[NXProject machoURL]` now redirects into the real bundle, so
  already-imported projects work without re-importing; new projects and the
  importer use `$(NXExecutable).app`.

## 1.11.0 — 2026-11-07

- **Export as Swift Playgrounds App (.swiftpm)**: long-press a project, or
  swipe it right > Export. Writes `Package.swift` (`.iOSApplication`, target
  `AppModule`, path `.`), copies the Swift files with their folders, turns loose
  images (`name.png`, `name@2x.png`…) into `Assets.xcassets` image sets, puts
  other resources in `Resources/` and saves the package with "Export to Files".
  It warns about C/Objective-C files (left out), a missing SwiftUI `@main App`,
  `Bundle.module`, and usage descriptions to re-add in App Settings.
- **Swipe actions in the project list**: swipe left for **Delete** (asks
  first), swipe right for **Export** (Nyxian `.zip` or `.swiftpm`).

## 1.10.0 — 2026-11-07

- **GitHub sync** without a git binary (REST "Git Data" API):
  - ⋯ > **GitHub** in a project: *Commit and Push…*, *Pull*, *Repository…*
    (owner/repo + branch) and *Account…* (personal access token, kept in the
    Keychain of this device only).
  - Push refuses when GitHub has commits the project does not have (pull
    first). The first push into an existing branch keeps the files that only
    exist on GitHub.
  - Pull never overwrites a file you changed since the last sync (it is
    reported as a conflict) and only deletes local files you did not touch.
  - The sync state lives in `Config/GitHub.plist`, which is never pushed.
- **Clone from GitHub…** in the import button of the Projects screen: a Nyxian
  project is downloaded and stays linked; a Swift Playgrounds app
  (`Package.swift`) is converted like an imported `.swiftpm`.

## 1.9.1 — 2026-11-07

- Build fix for 1.7.0: `MDKFile.fileURL` is optional in Swift; the open-tabs
  registry and Rename Symbol now unwrap it.

## 1.9.0 — 2026-11-07

- **Fix-its**: **⌥⌘↩** (or the new wrench button in the editor toolbar) applies
  the compiler's suggested fix for the caret's line (a list when there are
  several); **⌃⌥⌘F** applies every fix in the file after a confirmation. The file
  is re-checked first so the positions match what is on screen; the result is
  a single undoable edit.
- Fixes come from Clang's stored diagnostics and from Swift's
  `DiagnosticInfo::FixIts` (`CCASTUnitCopyFixIts`, `-[MDKASTUnit fixIts]`,
  `-[NXLanguageServer getFixIts]`).

## 1.8.0 — 2026-11-07

- **Parameter help**: typing `(` or `,` in a call shows a bubble above the caret
  with the function's signature, the current argument in bold and its
  documentation; `)` or moving to another line closes it, **Esc** too, and
  **⌃⇧Space** shows it on demand. Swift uses the compiler's signature help
  (`IDEInspectionInstance::signatureHelp`); C/ObjC/C++ use Clang's overloads.
- **Documentation in suggestions**: the selected suggestion's doc comment is shown
  under the list (Clang brief comments, Swift doc comments).
- `CCASTUnitCopySignatureHelpAtLocation`, `-[MDKASTUnit signatureHelpAtLocation:]`,
  `-[NXLanguageServer signatureHelpAtLine:utf8Column:content:]`.

## 1.7.0 — 2026-11-07

- **Format Document (⌃I)**: C, Objective-C and C++ with clang-format (LLVM style,
  tab indentation, lines are never re-wrapped; `CCCopyFormattedSource`);
  Swift with a brace-depth re-indenter (`case` aligned with `switch`,
  multi-line strings left untouched). One undoable edit.
- **Rename Symbol (⌃⌘E)**: whole-word rename across every project text file.
  Shows how many occurrences in how many files before applying. Open tabs are
  edited in place (undo with ⌘Z); closed files are written directly. Text
  based: matches in comments and strings are renamed too.
- **Customization toggles**: "Code Completion" and "Shortcut List (hold ⌘)".
- Console tap-to-open stays iPad-only: the iPhone layout has no console pane.

## 1.6.0 — 2026-11-07

- **Shortcut list**: hold **⌘ alone for 2 seconds** to see the keyboard
  shortcuts of the current screen (read live from the app's key commands, with
  Spanish names). It closes when ⌘ is released or any other key is pressed.
  Uses GameController's keyboard input (`KeyboardShortcutsHUD`, ContentView.swift).
- **Fork version in Settings**: the footer shows "Fork doctoralvarez 1.6.0" under
  Nyxian's own version. Source of truth: `NYXIAN_FORK_VERSION` in
  `Config.xcconfig` (→ `NXForkVersion` in Info.plist); bump it with every release.
- **Editor font size 20 by default** (was 12); the stepper now goes up to 32. An
  existing setting still at the old default 12 is moved to 20 once.

## 1.5.0 — 2026-11-07

### Code completion phase 2: Swift
- Swift files get completions from the Swift compiler itself
  (`swift::ide::IDEInspectionInstance`, the engine behind SourceKit), already
  bundled in Nyxian's toolchain (`libswiftIDE`/`libswiftIDETool`), so no LLVM
  rebuild was needed.
- Understands types: members after `.`, argument labels, result types; nearer
  scopes (locals, members, this module) are listed before the SDK.
- Functions are inserted as `name()` with the caret inside the parentheses.
- The engine keeps the last type-checked AST and reuses it while typing inside
  function bodies. While it is busy, keystrokes use the word suggestions.
- Files: `CCASTUnit.cpp/.h`, `NXLanguageServer.h/.m`, `CodeEditor.swift`.

## 1.4.1 — 2026-11-07

- Build fix in `CCASTUnit.cpp`: include `clang/Frontend/FrontendActions.h`.

## 1.4.0 — 2026-11-07

### Code completion (improvement 9, phases 0 and 1)
- A suggestion list appears under the caret after typing 2+ letters of a word.
  **Tab** or **Return** accepts, **↑/↓** choose, **Esc** dismisses, or tap a row.
- **Phase 0 (all languages, Swift included):** words from the file being edited,
  the rest of the project and a built-in vocabulary (Swift keywords, common
  Swift/SwiftUI/Charts names; C/Objective-C keywords and common APIs).
- **Phase 1 (C, Objective-C, C++):** real completions from Clang
  (`ASTUnit::CodeComplete`), including members after `.` and `->`, with result
  types. Falls back to phase 0 until the file has been parsed once.
- Files: `CCASTUnit.cpp/.h` (CoreCompiler), `MDKASTUnit.h/.m`,
  `NXLanguageServer.h/.m`, `CodeEditor.swift`, `CodeEditorCoordinator.swift`.

## 1.3.1 — 2026-11-07

- Build fix in `FileList.swift` (search / quick open): `project.url` stored as a
  non-optional `URL`.

## 1.3.0 — 2026-11-07

### Editor and workspace
- **Search in Project** (⇧⌘F on iPad, or ⋯ > Search in Project): finds text in
  every project file; tapping a result opens the file at that line.
- **Open Quickly** (⇧⌘O on iPad, or ⋯ > Open Quickly): type part of a file name.
- **Move lines** up / down with ⌥⌘↑ / ⌥⌘↓.
- **Tappable runtime errors**: "file X.swift, line N" (Swift traps) and
  "path/X.swift:N:M" printed in the iPad console are underlined; tapping one
  opens that file and line.

### Projects
- **Import Swift Playgrounds apps (.swiftpm)** with the existing import button,
  as a folder or zipped. Becomes a SwiftUI app project; name, bundle ID and
  version come from Package.swift; images in Assets.xcassets become loose files.
  It warns about Swift package dependencies, `Bundle.module` and asset-catalog
  items that cannot be compiled on the device (colors, app icon).

Files: `CodeEditor.swift`, `FileList.swift`, `FileList+iPad.swift`,
`ContentView.swift`, `NXConsoleView.m`.

### CI (on main)
- Weekly "Check upstream (emexLabs)" workflow; `actions/checkout@v5`.

## 1.2.0 — 2026-11-07

### File list (project editor)
- Selection mode (⋯ > Select) gets a "Select All" button right after Delete.
  It turns into "Deselect All" once every file is selected, and back again.
  Delete, Copy and Share then act on whatever is selected.
- Checkmarks no longer disappear from selected rows while scrolling.
- File: `Nyxian/UI/FileList/FileList.swift`.

## 1.1.0 — 2026-11-07

### Boot
- New "Boot bundled IDE (this fork)" setting, on by default (Recovery > Settings).
  A normal boot now loads the IDE built into this IPA (`SuperSlot.dylib`) instead
  of downloading and booting the official emexLabs ROM from OTA, so the fork's
  changes are what actually runs. Turn it off to use a flashed/official ROM.
- "Restore Defaults" turns it back on.
- File: `Nyxian/UI/BootViewController.swift`.

## 1.0.0 — 2026-11-06

### Editor
- Find & Replace using the system find navigator (UIFindInteraction via Runestone).
  - ⌘F find, ⌥⌘F find and replace, ⌘G next match, ⇧⌘G previous match.
  - Magnifying-glass button in the on-screen editor toolbar for touch use.
- ⌘/ toggles `//` comments on the selected lines (C, ObjC, C++, Swift).
- ⌘] / ⌘[ shift the selected lines right / left.
- ⌘D duplicates the current line or selected lines.
- ⌘L go to line.

### iPad workspace
- ⌘B builds (compile and link) without signing, installing or running.
- ⇧⌘I opens the Issue Navigator.

### Issue Navigator
- Rows that navigate show "Line N, Col M" and a disclosure chevron.
- `path:line:col` references inside linker / internal messages are tappable.
- Fixed a possible crash when tapping the "Contains no messages" placeholder row.

Files: `Nyxian/UI/CodeEditor/CodeEditor.swift`,
`Nyxian/UI/FileList/FileList+iPad.swift`,
`Nyxian/LindChain/IDEBuilder/NXBuilder.swift`,
`Nyxian/LindChain/IDEFoundation/Project+Debug.swift`.
