#!/usr/bin/env python3
"""Pulls base64-encoded screenshots out of a `flutter test` log.

The integration test (integration_test/app_screenshots_test.dart) prints
each screenshot as base64 between ===SCREENSHOT_BEGIN:name=== and
===SCREENSHOT_END:name=== marker lines, since the app's sandboxed
filesystem gets torn down (uninstalled) before a CI script would
otherwise get a chance to pull the files out of the simulator/emulator.

Usage: python3 extract_screenshots.py <log_file> <output_dir>
"""
import base64
import os
import sys


def main():
    if len(sys.argv) != 3:
        print("Usage: extract_screenshots.py <log_file> <output_dir>")
        sys.exit(1)

    log_path, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)

    with open(log_path, encoding="utf-8", errors="ignore") as f:
        lines = f.readlines()

    name = None
    chunks = []
    saved = 0
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("===SCREENSHOT_BEGIN:") and stripped.endswith("==="):
            name = stripped[len("===SCREENSHOT_BEGIN:"):-3]
            chunks = []
            continue
        if stripped.startswith("===SCREENSHOT_END:") and stripped.endswith("==="):
            if name:
                data = base64.b64decode("".join(chunks))
                out_path = os.path.join(out_dir, f"{name}.png")
                with open(out_path, "wb") as out:
                    out.write(data)
                print(f"Extracted {out_path} ({len(data)} bytes)")
                saved += 1
            name = None
            chunks = []
            continue
        if name is not None:
            chunks.append(stripped)

    print(f"Done. {saved} screenshot(s) extracted to {out_dir}")


if __name__ == "__main__":
    main()
