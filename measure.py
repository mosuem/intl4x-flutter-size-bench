#!/usr/bin/env python3
"""Measure Android arm64 APK and Web JS/Wasm release sizes for the 6 apps."""

import gzip
import os
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
APPS = [
    "small_before",
    "small_during",
    "small_after",
    "large_before",
    "large_during",
    "large_after",
]


def gz_len(data: bytes) -> int:
    return len(gzip.compress(data, compresslevel=6))


def measure_apk(app: str) -> dict[str, int] | None:
    apk = ROOT / app / "build/app/outputs/flutter-apk/app-release.apk"
    if not apk.exists():
        return None
    gz_all = libapp = libapp_gz = icu = icu_gz = assets_zip = fll_zip = fll_gz = 0
    with zipfile.ZipFile(apk) as z:
        for info in z.infolist():
            data = z.read(info.filename)
            g = gz_len(data)
            gz_all += g
            name = info.filename
            if name == "lib/arm64-v8a/libapp.so":
                libapp, libapp_gz = info.file_size, g
            elif name == "lib/arm64-v8a/libicu4x.so":
                icu, icu_gz = info.file_size, g
            elif name.startswith("assets/flutter_assets/"):
                assets_zip += info.compress_size
                if "flutter_localized_locales" in name:
                    fll_zip += info.compress_size
                    fll_gz += g
    return {
        "apk": apk.stat().st_size,
        "gz": gz_all,
        "libapp": libapp,
        "libapp_gz": libapp_gz,
        "icu": icu,
        "icu_gz": icu_gz,
        "assets_zip": assets_zip,
        "fll_zip": fll_zip,
        "fll_gz": fll_gz,
    }


def measure_web(app: str) -> dict[str, int] | None:
    js = ROOT / app / "build/web_js/main.dart.js"
    wasm = ROOT / app / "build/web_wasm/main.dart.wasm"
    if not js.exists() and not wasm.exists():
        return None
    return {
        "js_gz": gz_len(js.read_bytes()) if js.exists() else 0,
        "wasm_gz": gz_len(wasm.read_bytes()) if wasm.exists() else 0,
    }


def fmt_delta(num_bytes: int) -> str:
    if abs(num_bytes) >= 1024 * 1024:
        return f"{num_bytes / (1024 * 1024):+.2f} MiB"
    return f"{num_bytes / 1024:+.1f} KiB"


def main() -> int:
    apks = {app: measure_apk(app) for app in APPS}
    webs = {app: measure_web(app) for app in APPS}

    print("=== Android arm64 release APK (binary KiB / MiB) ===")
    for app in APPS:
        s = apks[app]
        if not s:
            print(f"{app:14s}  missing")
            continue
        print(
            f"{app:14s}  APK={s['apk']/1048576:6.2f} MiB  "
            f"gz={s['gz']/1048576:5.2f} MiB  "
            f"libapp={s['libapp']/1024:7.1f} KiB  "
            f"libicu4x={s['icu']/1024:7.1f} KiB  "
            f"assets_zip={s['assets_zip']/1024:7.1f} KiB"
        )

    print("\n=== Deltas vs *_before ===")
    for group in ("small", "large"):
        ab = apks[f"{group}_before"]
        wb = webs[f"{group}_before"]
        for stage in ("during", "after"):
            name = f"{group}_{stage}"
            parts = [f"{name:14s}"]
            if ab and apks[name]:
                ac = apks[name]
                parts.append(f"dAPK={fmt_delta(ac['apk'] - ab['apk']):>10s}")
                parts.append(f"dGZ={fmt_delta(ac['gz'] - ab['gz']):>10s}")
            if wb and webs[name]:
                wc = webs[name]
                parts.append(
                    f"dWebJS={fmt_delta(wc['js_gz'] - wb['js_gz']):>10s}  "
                    f"dWebWasm={fmt_delta(wc['wasm_gz'] - wb['wasm_gz']):>10s}"
                )
            print("  ".join(parts))
    return 0


if __name__ == "__main__":
    sys.exit(main())
