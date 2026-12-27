"""Records the help clips (CR-10-B) on an Android emulator.

Runs integration_test/help_scenes_test.dart once per language. Each scene
prints HELP_SCENE_START/END markers; this script records the screen between
them with `adb screenrecord` and converts the video with ffmpeg into
help/media/<lang>/<scene>.webp (animated) and <scene>-poster.png (first
frame, shown when the reader prefers reduced motion).

Usage (from platewise/):
    python tool/help_capture/capture.py [--device emulator-5554]
        [--locale en,de] [--scene capture,barcode] [--keep-video]

Needs: Flutter, an emulator or device in adb, ffmpeg with libwebp_anim.
See tool/help_capture/README.md for the emulator setup.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

PACKAGE = "app.platewise"
ROOT = Path(__file__).resolve().parents[2]  # platewise/
MEDIA = ROOT / "help" / "media"
TEST = "integration_test/help_scenes_test.dart"
MARKER = re.compile(r"HELP_SCENE_(START|END) (\S+)")

# Output size: 360 px wide like the stills; 12 fps keeps files small.
WIDTH = 360
FPS = 12
CLIP_LIMIT_BYTES = 700 * 1024


def find_adb() -> str:
    for var in ("ANDROID_HOME", "ANDROID_SDK_ROOT"):
        if os.environ.get(var):
            cand = Path(os.environ[var]) / "platform-tools" / "adb"
            for c in (cand, cand.with_suffix(".exe")):
                if c.exists():
                    return str(c)
    local = Path(os.environ.get("LOCALAPPDATA", "")) / "Android/Sdk/platform-tools/adb.exe"
    if local.exists():
        return str(local)
    found = shutil.which("adb")
    if not found:
        sys.exit("adb not found: set ANDROID_HOME or put adb on PATH.")
    return found


def tool(name: str) -> str:
    found = shutil.which(name)
    if not found:
        sys.exit(f"{name} not found on PATH.")
    return found


class Device:
    def __init__(self, adb: str, serial: str):
        self.adb, self.serial = adb, serial

    def ok(self, *args: str) -> bool:
        return subprocess.run([self.adb, "-s", self.serial, *args],
                              capture_output=True).returncode == 0

    def run(self, *args: str, check: bool = False) -> str:
        res = subprocess.run([self.adb, "-s", self.serial, *args],
                             capture_output=True, text=True, encoding="utf-8",
                             errors="replace")
        if check and res.returncode != 0:
            sys.exit(f"adb {' '.join(args)} failed: {res.stderr.strip()}")
        return res.stdout

    def shell(self, *args: str) -> str:
        return self.run("shell", *args)

    def demo_mode(self, on: bool) -> None:
        """A clean status bar: fixed clock, full battery, no notifications."""
        def broadcast(*extra: str) -> None:
            self.shell("am", "broadcast", "-a", "com.android.systemui.demo", *extra)

        if not on:
            broadcast("-e", "command", "exit")
            return
        self.shell("settings", "put", "global", "sysui_demo_allowed", "1")
        broadcast("-e", "command", "enter")
        broadcast("-e", "command", "clock", "-e", "hhmm", "0941")
        broadcast("-e", "command", "battery", "-e", "level", "100",
                  "-e", "plugged", "false")
        broadcast("-e", "command", "network", "-e", "wifi", "show",
                  "-e", "level", "4")
        broadcast("-e", "command", "network", "-e", "mobile", "hide")
        broadcast("-e", "command", "notifications", "-e", "visible", "false")

    def wait_for_boot(self, timeout_s: int = 300) -> None:
        end = time.time() + timeout_s
        while self.shell("getprop", "sys.boot_completed").strip() != "1":
            if time.time() > end:
                sys.exit(f"{self.serial} did not finish booting.")
            time.sleep(3)

    def normal_animations(self) -> None:
        for key in ("window_animation_scale", "transition_animation_scale",
                    "animator_duration_scale"):
            self.shell("settings", "put", "global", key, "1")


def pick_device(adb: str, wanted: str | None) -> Device:
    out = subprocess.run([adb, "devices"], capture_output=True, text=True).stdout
    serials = [l.split()[0] for l in out.splitlines()[1:]
               if l.strip().endswith("device")]
    if wanted:
        if wanted not in serials:
            sys.exit(f"{wanted} is not connected (have: {serials or 'none'}).")
        return Device(adb, wanted)
    emulators = [s for s in serials if s.startswith("emulator-")]
    if not emulators:
        sys.exit("No emulator running. Start one (see README.md) or pass --device.")
    return Device(adb, emulators[0])


def convert(ffmpeg: str, video: Path, out_dir: Path, name: str) -> tuple[Path, Path]:
    clip = out_dir / f"{name}.webp"
    poster = out_dir / f"{name}-poster.png"
    scale = f"scale={WIDTH}:-2:flags=lanczos"
    subprocess.run([ffmpeg, "-v", "error", "-y", "-i", str(video),
                    "-vf", f"fps={FPS},{scale}", "-an",
                    "-c:v", "libwebp_anim", "-quality", "70",
                    "-compression_level", "6", "-loop", "0", str(clip)],
                   check=True)
    subprocess.run([ffmpeg, "-v", "error", "-y", "-ss", "0.5", "-i", str(video),
                    "-frames:v", "1", "-vf", scale, str(poster)], check=True)
    return clip, poster


def record_locale(dev: Device, flutter: str, ffmpeg: str, lang: str,
                  scenes: str | None, work: Path, keep: bool) -> list[Path]:
    out_dir = MEDIA / lang
    out_dir.mkdir(parents=True, exist_ok=True)
    cmd = [flutter, "test", TEST, "-d", dev.serial,
           f"--dart-define=HELP_LOCALE={lang}"]
    if scenes:
        cmd.append(f"--dart-define=HELP_SCENE={scenes}")
    print(f"[{lang}] {' '.join(cmd[1:])}", flush=True)
    proc = subprocess.Popen(cmd, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True,
                            encoding="utf-8", errors="replace")
    recorder: subprocess.Popen | None = None
    current = None
    finished: list[threading.Thread] = []
    tail: list[str] = []
    assert proc.stdout
    for line in proc.stdout:
        tail = (tail + [line.rstrip()])[-40:]
        if "HELP_SCENES_READY" in line:
            # Installed by now: allow notifications so cook-mode timers don't
            # open a permission dialog during a recording.
            dev.shell("pm", "grant", PACKAGE, "android.permission.POST_NOTIFICATIONS")
        m = MARKER.search(line)
        if not m:
            continue
        kind, name = m.groups()
        remote = f"/sdcard/help_{name}.mp4"
        if kind == "START":
            if recorder:  # the previous scene failed before its END marker
                dev.shell("pkill", "-INT", "screenrecord")
                recorder.wait(timeout=10)
                dev.shell("rm", "-f", f"/sdcard/help_{current}.mp4")
                print(f"[{lang}] {current}: failed, not recorded", flush=True)
            current = name
            recorder = subprocess.Popen(
                [dev.adb, "-s", dev.serial, "shell", "screenrecord",
                 "--bit-rate", "8000000", remote],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print(f"[{lang}] recording {name}", flush=True)
        elif kind == "END" and recorder and current == name:
            # Stop and pull off the reading loop: the next scene starts a few
            # seconds after this marker, and its START must not be read late.
            finished.append(threading.Thread(
                target=_stop_and_pull,
                args=(dev, recorder, remote, work / f"{lang}-{name}.mp4", name),
                daemon=True))
            finished[-1].start()
            recorder = None
    code = proc.wait()
    if recorder:
        recorder.kill()
    for t in finished:
        t.join()
    if code != 0:
        print("\n".join(tail))
        print(f"[{lang}] flutter test failed (exit {code}); keeping the "
              "scenes that finished.", flush=True)

    written: list[Path] = []
    for video in sorted(work.glob(f"{lang}-*.mp4")):
        name = video.stem[len(lang) + 1:]
        clip, poster = convert(ffmpeg, video, out_dir, name)
        written += [clip, poster]
        if keep:
            shutil.copy(video, out_dir / f"{name}.mp4")
        size = clip.stat().st_size
        note = "  ⚠ over the 700 KB limit" if size > CLIP_LIMIT_BYTES else ""
        print(f"[{lang}] {name}: {size // 1024} KB{note}", flush=True)
    if code != 0:
        sys.exit(1)
    return written


def _stop_and_pull(dev: Device, recorder: subprocess.Popen, remote: str,
                   video: Path, name: str) -> None:
    # Only one recorder runs at a time, so stopping all of them is safe.
    dev.shell("pkill", "-INT", "screenrecord")
    try:
        recorder.wait(timeout=10)
    except subprocess.TimeoutExpired:
        recorder.kill()
    time.sleep(0.5)  # let screenrecord finish writing the file
    if not dev.ok("pull", remote, str(video)):
        print(f"  {name}: no recording was pulled", flush=True)
    dev.shell("rm", "-f", remote)


def main() -> None:
    # Flutter output contains box-drawing characters; Windows consoles default
    # to a legacy code page.
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--device")
    ap.add_argument("--locale", default="en,de")
    ap.add_argument("--scene", help="comma-separated scene names")
    ap.add_argument("--keep-video", action="store_true",
                    help="also keep the raw mp4 next to each clip")
    args = ap.parse_args()

    adb, flutter, ffmpeg = find_adb(), tool("flutter"), tool("ffmpeg")
    dev = pick_device(adb, args.device)
    print(f"Device: {dev.serial}", flush=True)
    dev.wait_for_boot()
    dev.normal_animations()
    dev.demo_mode(True)
    written: list[Path] = []
    try:
        with tempfile.TemporaryDirectory(prefix="help_capture") as tmp:
            for lang in args.locale.split(","):
                written += record_locale(dev, flutter, ffmpeg, lang.strip(),
                                         args.scene, Path(tmp), args.keep_video)
    finally:
        dev.demo_mode(False)
    total = sum(p.stat().st_size for p in MEDIA.rglob("*") if p.is_file())
    print(f"Wrote {len(written)} files. help/media total: {total / 1024 / 1024:.1f} MB")


if __name__ == "__main__":
    main()
