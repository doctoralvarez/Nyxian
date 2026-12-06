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
 Fork doctoralvarez/Nyxian — version 1.5.1
 Changelog:
  - 1.5.1 (2026-12-06): a Swift batch that fails without an error in the code
    is run once more here to show what the compiler printed, then its files
    are compiled one by one (the build goes on) and batches stay off on this
    device until Settings › Toolchain › Swift in Batches is turned on again.
  - 1.5.0 (2026-12-06): a Swift batch (several primary files in one run):
    the issues of each of its files are cleared and shown on that file.
  - 1.4.0 (2026-11-29): several builds at once (parallel .ipa exports): each
    times its own jobs and keeps its own Swift lists, and the cores are
    shared between the builds running (fewer threads each, less memory).
  - 1.3.0 (2026-11-29): builds left running outside Nyxian: while Nyxian is in
    the background a job runs inside Nyxian (iOS suspends the compile daemon,
    and jobs sent to it paused or failed with "Couldn't keep connection with
    remote compilation service instance."); a job the daemon loses is run
    again inside Nyxian instead of failing the build.
  - 1.2.0 (2026-11-17): every job is timed for Build Times.
  - 1.1.0 (2026-11-16): no more silent "Failed to run project.": errors
    without a file ("could not build module", "unable to open output file",
    ...) are shown under Internal (they were dropped), and a step that fails
    without any message says which one and on which file.
  - 1.0.0 (2026-11-15): threads from ForkBuildSpeed (every core with more
    memory); a finished Swift job is reported for the "nothing changed"
    skip, and in one pass the diagnostics left by single-file builds go.
*/

import MobileDevelopmentKit

extension NXBuilder: MDKPhaseRunnerDelegate {
    func runner(_ runner: MDKPhaseRunner,
                phase: MDKPhase, execute job: MDKJob,
                withOutDiagnostics diagnostics: AutoreleasingUnsafeMutablePointer<NSArray>?,
                withOutMainSource mainSource: AutoreleasingUnsafeMutablePointer<NSString>?) -> Bool {
        var localDiags: NSArray?
        var localSource: NSString?
        
        let jobStart = CFAbsoluteTimeGetCurrent()
        defer { self.forkTimer?.job(ForkBuildTimer.kind(of: job), start: jobStart, end: CFAbsoluteTimeGetCurrent()) }
        var ok: Bool
        if self.useRemoteServiceIfAvailable,
            let remoteCompiler = self.remoteCompiler,
            !NXRemoteCompiler.hostInBackground() {
            let remoteOK = remoteCompiler.execute(job, with: &localDiags, withMainSource: &localSource)
            /* fork 1.3.0: the daemon was lost (suspended in the background, or ended): run it here */
            let lost = !remoteOK && ((localDiags as? [MDKDiagnostic]) ?? []).contains {
                $0.type == .internal && ($0.message.contains("remote compilation") )
            }
            if lost {
                localDiags = nil
                localSource = nil
                ok = job.execute(withOutDiagnostics: &localDiags, withOutMainSource: &localSource)
            } else {
                ok = remoteOK
            }
        } else {
            /* fork 1.3.0: also while Nyxian is in the background (the background task keeps this process running) */
            ok = job.execute(withOutDiagnostics: &localDiags, withOutMainSource: &localSource)
        }

        /* fork 1.5.1: a batch that failed without an error in the code: file by file instead */
        if !ok, job.type == .swiftCompiler, ForkSwiftBatch.primaries(of: job).count > 1,
           !((localDiags as? [MDKDiagnostic]) ?? []).contains(where: { $0.level == .error || $0.level == .fatal }),
           let singles = ForkSwiftBatch.originalJobs(of: job) {
            var printed = ""
            _ = ForkStderrCapture.run(into: &printed) {
                var d: NSArray?
                var m: NSString?
                return job.execute(withOutDiagnostics: &d, withOutMainSource: &m)
            }
            UserDefaults.standard.set(true, forKey: ForkSwiftBatch.failedKey)
            let reason = printed.trimmingCharacters(in: .whitespacesAndNewlines)
            self.database.addMessage(message: "Swift in Batches failed on this device\(reason.isEmpty ? "" : " (" + String(reason.prefix(600)) + ")"); its files were compiled one by one instead, and batches are off until Settings › Toolchain › Swift in Batches is turned on again.", severity: .warning)
            var merged: [MDKDiagnostic] = []
            var allOK = true
            for single in singles {
                var d: NSArray?
                var m: NSString?
                let one = single.execute(withOutDiagnostics: &d, withOutMainSource: &m)
                allOK = allOK && one
                merged += (d as? [MDKDiagnostic]) ?? []
            }
            ok = allOK
            localDiags = merged as NSArray
        }
        if let diags = localDiags {
            diagnostics?.pointee = diags
        }
        if let source = localSource {
            mainSource?.pointee = source
        }

        return ok
    }
    
    func runner(_ runner: MDKPhaseRunner,
                multithreadingThreadCountFor phase: MDKPhase) -> CFIndex {
        /* fork: every core when there is more memory */
        /* fork 1.4.0: shared between the builds running at once */
        let builds = max(1, ForkParallelExport.runningCount + (NXBuilder.builds ? 1 : 0))
        return CFIndex(max(1, ForkBuildSpeed.threads / builds))
    }
    
    func runner(_ runner: MDKPhaseRunner,
                phase: MDKPhase,
                finishedRunning job: MDKJob,
                withResultingDiagnostics diagnostics: [MDKDiagnostic]?,
                withMainSource mainSource: String?,
                wasSuccessful success: Bool) {
        /* fork: the last good Swift job records the sources for the next skip */
        if job.type == .swiftCompiler {
            ForkBuildSpeed.finishedSwiftJob(success: success, manifestURL: self.project.cacheURL.appendingPathComponent("fork-swift-sources.txt"))
            /* one pass: diagnostics come as "wmo"; clear what single files left before */
            if let mainSource = mainSource, !mainSource.hasSuffix(".swift") {
                for source in ForkBuildSpeed.swiftJobFiles(job).sources {
                    self.database.removeFileDebug(ofPath: source)
                }
            }
        }
        /* fork: messages without a file used to vanish (grouped by an empty path) */
        let fileless = (diagnostics ?? []).filter {
            ($0.fileSourceLocation?.fileURL.path ?? "").isEmpty && $0.level != .note && $0.level != .remark
        }
        for item in fileless {
            self.database.addMessage(message: item.message, severity: item.level)
        }
        if !success && (diagnostics ?? []).filter({ $0.level == .error || $0.level == .fatal }).isEmpty {
            let file = ForkIncrementalSwift.primaryFile(of: job)
                ?? job.inputFileURLs?.first?.path
                ?? ForkBuildSpeed.swiftJobFiles(job).sources.first
                ?? (job.baseArguments ?? []).prefix(3).joined(separator: " ")
            let kind: String
            switch job.type {
            case .swiftCompiler: kind = "Swift compile"
            case .compiler: kind = "C / Objective-C compile"
            case .linker: kind = "link"
            default: kind = "build"
            }
            let name = (file as NSString).lastPathComponent
            self.database.addMessage(message: "The \(kind) step for \(name) stopped without a message: the compiler may have crashed or run out of memory.", severity: .error)
        }
        /* fork 1.5.0: a batch: each primary file's issues on that file */
        let batchPrimaries = job.type == .swiftCompiler ? ForkSwiftBatch.primaries(of: job) : []
        if batchPrimaries.count > 1 {
            for primary in batchPrimaries { self.database.removeFileDebug(ofPath: primary) }
            let originals = Dictionary(uniqueKeysWithValues: batchPrimaries.map {
                ((ForkPreviewStripping.originalPath($0) as NSString).standardizingPath, $0)
            })
            let filed = (diagnostics ?? []).filter { !($0.fileSourceLocation?.fileURL.path ?? "").isEmpty }
            let byFile = Dictionary(grouping: filed) { item -> String in
                let path = (ForkPreviewStripping.originalPath(item.fileSourceLocation?.fileURL.path ?? "") as NSString).standardizingPath
                return originals[path] ?? batchPrimaries[0]
            }
            for (originator, items) in byFile {
                self.database.appendDebug(originatorPath: originator, synItems: items)
            }
            return
        }
        if let diagnostics = diagnostics,
           let mainSource = mainSource {
            self.database.removeFileDebug(ofPath: mainSource)
            if job.type == .linker {
                self.database.addDiagnosticMessages(title: "Linker", items: diagnostics, clearPrevious: true)
            } else {
                self.database.appendDebug(originatorPath: mainSource, synItems: diagnostics)
            }
        }
    }
}

