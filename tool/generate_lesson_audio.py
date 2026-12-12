#!/usr/bin/env python3
"""Render any missing lesson-audio clips listed in the manifest.

Uses the Arabic neural TTS available on the maintainer's machine
(/opt/hatch/bin/tts) at reduced speed, then trims edge silence,
normalises loudness and compresses to mono 22.05 kHz / 40 kbps MP3.
Existing clips are never re-rendered. See docs/lesson_audio.md.
"""
import concurrent.futures
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "assets", "audio", "lessons")
TTS = os.environ.get("LESSON_TTS", "/opt/hatch/bin/tts")


def render(item):
    speech, filename = item
    dest = os.path.join(DIR, filename)
    if os.path.exists(dest) and os.path.getsize(dest) > 1000:
        return speech, "skip"
    raw = dest + ".raw.mp3"
    for _ in range(3):
        proc = subprocess.run(
            [TTS, "speak", "--language", "ar", "--speed", "70",
             "--output", raw, "--text-stdin"],
            input=(speech + ".").encode(),
            capture_output=True,
            timeout=180,
        )
        if proc.returncode == 0 and os.path.exists(raw):
            break
    else:
        return speech, "FAIL tts"
    proc = subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", raw, "-af",
         "silenceremove=start_periods=1:start_threshold=-45dB:"
         "start_silence=0.05,areverse,"
         "silenceremove=start_periods=1:start_threshold=-45dB:"
         "start_silence=0.08,areverse,"
         "loudnorm=I=-16:TP=-1.5:LRA=11",
         "-ac", "1", "-ar", "22050", "-b:a", "40k", dest],
        capture_output=True,
    )
    os.remove(raw)
    return speech, "ok" if proc.returncode == 0 else "FAIL ffmpeg"


def main():
    with open(os.path.join(DIR, "manifest.json"), encoding="utf-8") as fh:
        manifest = json.load(fh)
    fails = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for speech, result in pool.map(render, sorted(manifest.items())):
            if result.startswith("FAIL"):
                fails.append((speech, result))
    print(f"{len(manifest)} clips, {len(fails)} failures: {fails}")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
