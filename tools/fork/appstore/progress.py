#!/usr/bin/env python3
# fork doctoralvarez/Nyxian — version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-15 20:45 America/Mazatlan): what Xcode is doing, for Nyxian's
#    Settings › App Store Connect › Last upload. Writes <request>-status.json on
#    the private release (appstore-requests): which Mac (yours, self-hosted, with
#    its name, or GitHub's), the step, an approximate percentage, the target and
#    the minutes. "set" writes it once; "watch" follows xcodebuild's log while it
#    runs (archive: Swift compile / link / sign per target; upload: Xcode's own
#    "Progress N%" lines) and writes it every 15 s when it changes.
#    Python 3.8+ (the python3 of macOS's command line tools), no packages.
#
# Usage:  progress.py set <stage> <percent> <text>
#         progress.py watch <archive|upload> <pid>
# Env:    WORK, REQUEST, SDK_REPO, RELEASE, GH_TOKEN, RUNNER_NAME, RUNNER_ENVIRONMENT, RUNNER_OS

import json
import math
import os
import re
import subprocess
import sys
import time

WORK = os.environ.get("WORK", "")
REQUEST = os.environ.get("REQUEST", "")
STARTED = time.time()


def runner():
    """Which Mac: the self-hosted one (with its name) or GitHub's"""
    env = os.environ.get("RUNNER_ENVIRONMENT", "")
    name = os.environ.get("RUNNER_NAME", "")
    self_hosted = env == "self-hosted" or (env == "" and not name.startswith("GitHub Actions"))
    machine = ""
    if self_hosted:
        try:
            machine = subprocess.run(["scutil", "--get", "ComputerName"], capture_output=True, text=True, timeout=5).stdout.strip()
        except Exception:
            machine = ""
    return {"selfHosted": self_hosted, "runner": name, "machine": machine, "os": os.environ.get("RUNNER_OS", "")}


RUNNER = runner()


def started_at():
    """When the job started (kept in WORK so every step counts from the same moment)"""
    path = os.path.join(WORK, "out", "started.txt") if WORK else ""
    try:
        return float(open(path).read().strip())
    except Exception:
        if path:
            try:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                open(path, "w").write(str(STARTED))
            except Exception:
                pass
        return STARTED


def publish(stage, percent, text, target=""):
    if not REQUEST or REQUEST.startswith("selftest-") or not WORK:
        print("status:", stage, percent, text)
        return
    status = dict(RUNNER)
    status.update({
        "stage": stage,
        "percent": max(0, min(100, int(percent))),
        "text": text,
        "target": target,
        "started": started_at(),
        "updated": time.time(),
    })
    path = os.path.join(WORK, REQUEST + "-status.json")
    with open(path, "w") as f:
        json.dump(status, f)
    try:
        subprocess.run(["gh", "release", "upload", os.environ.get("RELEASE", "appstore-requests"),
                        "-R", os.environ.get("SDK_REPO", ""), path, "--clobber"],
                       capture_output=True, timeout=60)
    except Exception as e:
        print("status not sent:", e)


STEPS = [
    (r"^(SwiftCompile|CompileSwift|CompileSwiftSources|SwiftDriver|SwiftEmitModule|SwiftMergeGeneratedHeaders)\b", "Compiling Swift"),
    (r"^(CompileC|CompileAssetCatalog|CompileStoryboard|CompileXIB)\b", "Compiling resources"),
    (r"^Ld\b", "Linking"),
    (r"^(CodeSign|Sign)\b", "Signing"),
    (r"^(CopySwiftLibs|Copy|CpResource|CopyPNGFile|PBXCp)\b", "Copying files"),
    (r"^(ProcessInfoPlistFile|ProcessProductPackaging)\b", "Info.plist"),
    (r"^ExtractAppIntentsMetadata\b", "App Intents"),
    (r"^GenerateDSYMFile\b", "Debug symbols (dSYM)"),
    (r"^(Touch|RegisterExecutionPolicyException|Validate)\b", "Finishing the target"),
    (r"^(ComputeTargetDependencyGraph|CreateBuildDescription|WriteAuxiliaryFile|MkDir|CreateBuildDirectory)\b", "Preparing the build"),
]
TARGET = re.compile(r"\(in target '([^']+)'")


def targets_total():
    try:
        manifest = json.load(open(os.path.join(WORK, "request", "manifest.json")))
        return 1 + len(manifest.get("extensions") or [])
    except Exception:
        return 1


def read_log():
    try:
        with open(os.path.join(WORK, "out", "log.txt"), errors="replace") as f:
            return f.read().splitlines()
    except Exception:
        return []


def archive_state(lines, total, phase_started):
    """10 → 75 %: the targets linked so far, and a share of the current one by time (Xcode gives no per-file count in Release)"""
    linked = 0
    step, target = "Preparing the build", ""
    last_link_line = -1
    for i, line in enumerate(lines):
        if line.startswith("Ld "):
            linked += 1
            last_link_line = i
        for pattern, label in STEPS:
            if re.match(pattern, line):
                step = label
                m = TARGET.search(line)
                if m:
                    target = m.group(1)
                break
        if line.startswith("** ARCHIVE SUCCEEDED"):
            return 75, "Archive done", target
    linked = min(linked, total)
    elapsed = time.time() - phase_started
    share = 0.85 * (1 - math.exp(-elapsed / 150.0))
    if linked >= total:
        share = 0.95
    percent = 10 + 65 * min(1.0, (linked + share * (1 if linked < total else 0)) / total)
    text = step + (" · " + target if target else "") + " · target %d of %d" % (min(linked + 1, total), total)
    return percent, text, target


UPLOAD = re.compile(r"Progress\s+(\d+(?:\.\d+)?)%:?\s*(.*)")


def upload_state(lines):
    """85 → 99 %: Xcode's own "Progress N%: …" lines of the export / upload"""
    for line in reversed(lines):
        m = UPLOAD.search(line)
        if m:
            p = float(m.group(1))
            what = m.group(2).strip() or "Uploading to App Store Connect"
            return 85 + 14 * min(p, 100) / 100.0, what
        if "Upload succeeded" in line or "EXPORT SUCCEEDED" in line:
            return 99, "Upload succeeded"
    return 85, "Signing and uploading to App Store Connect"


def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except Exception:
        return False


def watch(kind, pid):
    phase_started = time.time()
    total = targets_total()
    last = None
    last_sent = 0.0
    while alive(pid):
        lines = read_log()
        if kind == "archive":
            percent, text, target = archive_state(lines, total, phase_started)
            state = ("archive", int(percent), text, target)
        else:
            percent, text = upload_state(lines)
            state = ("upload", int(percent), text, "")
        if state != last or time.time() - last_sent > 60:
            publish(*state)
            last = state
            last_sent = time.time()
        for _ in range(15):
            if not alive(pid):
                break
            time.sleep(1)


def main():
    if len(sys.argv) >= 2 and sys.argv[1] == "set":
        stage, percent, text = sys.argv[2], float(sys.argv[3]), " ".join(sys.argv[4:])
        publish(stage, percent, text)
    elif len(sys.argv) == 4 and sys.argv[1] == "watch":
        watch(sys.argv[2], int(sys.argv[3]))
    else:
        print(__doc__ or "usage: progress.py set|watch …")
        sys.exit(2)


if __name__ == "__main__":
    main()
