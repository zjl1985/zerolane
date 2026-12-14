"""Assemble an optional private review page from already-built exports.

Run tests/sector_capture.gd with --shots and export Web first. Native packages and MP4 files are
optional. The web server only exposes the explicit files in this manifest.
"""

import argparse
import gzip
import json
import math
import mimetypes
import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
ART = ROOT / "art"
SITE = BUILD / "site"
STILLS = ["patrol-0174", "workshop", "chart", "patrol-0673", "lunar", "dock"]
PACKAGES = [
    ("trailer", "Zerolane-sector.mp4", "自由巡航 MP4"),
    ("small", "Zerolane-sector-mobile.mp4", "小体积视频"),
    ("full", "Zerolane-escort.mp4", "日蚀线通关"),
    ("zip", "Zerolane-sector.zip", "视频 ZIP"),
    ("windows", "Zerolane-Windows.zip", "Windows 试玩版"),
    ("mac", "Zerolane-macOS.zip", "macOS 试玩版"),
    ("linux", "Zerolane-linux.zip", "Linux 试玩版"),
]


def write(dest, content):
    tmp = dest.with_suffix(dest.suffix + ".tmp")
    tmp.write_bytes(content)
    os.replace(tmp, dest)


def transfer(source, dest):
    if (
        dest.is_file()
        and source.stat().st_mtime_ns == dest.stat().st_mtime_ns
        and source.stat().st_size == dest.stat().st_size
    ):
        return
    tmp = dest.with_suffix(dest.suffix + ".tmp")
    shutil.copy2(source, tmp)
    os.replace(tmp, dest)


def bundle():
    games = SITE / "play"
    games.mkdir(exist_ok=True, parents=True)
    licenses = [ART / "CREDITS.md", ART / "type" / "Barlow-LICENSE.txt", ART / "type" / "Noto-LICENSE.txt"]
    write(SITE / "credits.txt", "\n\n".join(f.read_text() for f in licenses).encode())
    transfer(ART / "type" / "BarlowCondensed-SemiBold.ttf", SITE / "barlow.ttf")
    transfer(ART / "emblem.svg", SITE / "emblem.svg")
    for name in STILLS:
        image = name + ".jpg"
        transfer(BUILD / image, SITE / image)
    weight = 0
    for ext in ["html", "png", "js", "audio.worklet.js", "audio.position.worklet.js", "wasm", "pck"]:
        source = BUILD / "web" / ("index." + ext)
        if not source.exists() and ext == "png":
            continue
        dest = games / source.name
        transfer(source, dest)
        if ext in ["wasm", "pck", "js"]:
            packed = dest.with_suffix(dest.suffix + ".gz")
            if not packed.exists() or packed.stat().st_mtime < dest.stat().st_mtime:
                write(packed, gzip.compress(dest.read_bytes(), compresslevel=5, mtime=0))
            weight += packed.stat().st_size
        else:
            weight += source.stat().st_size
    lines = []
    info = {"volume": math.ceil(weight / 1e6), "links": []}
    for key, filename, label in PACKAGES:
        source = BUILD / filename
        if not source.is_file():
            continue
        transfer(source, SITE / filename)
        item = {"src": filename, "size": round(source.stat().st_size / 1e6, 1), "name": label}
        if filename.endswith("mp4"):
            seconds = round(
                float(
                    subprocess.check_output(
                        [
                            "ffprobe",
                            "-v",
                            "error",
                            "-show_entries",
                            "format=duration",
                            "-of",
                            "csv=p=0",
                            source,
                        ]
                    )
                )
            )
            item["duration"] = f"{seconds // 60:02d}:{seconds % 60:02d}"
        info[key] = item
        info["links"].append(item)
    if "trailer" in info:
        lines.append("自由巡航为连续 18 秒实机画面，使用已改装的夜隼号。测试飞行员控制，固定 30 帧录制。")
    else:
        lines.append("点击截图可放大，横屏可使用触控飞行。")
    if "full" in info:
        lines.append("日蚀线通关录像来自 0.3.0。")
    if "windows" in info:
        lines.append("Windows 包为 x86-64 版，未经签名和 Windows 实机验证。")
    if "mac" in info:
        lines.append("Mac 包支持 Intel 与 Apple 芯片，使用临时签名，未经 Apple 公证或 Mac 实机验证。")
    info["note"] = " ".join(lines)
    html = (ROOT / "web" / "portal.html").read_text()
    write(
        SITE / "index.html", html.replace("/*BUILD_META*/{}", json.dumps(info, ensure_ascii=False)).encode()
    )
    print(
        f"Built {SITE.name} | web transfer {info['volume']} MB | {len(info['links'])} downloads", flush=True
    )


def serve(host, port):
    from aiohttp import web

    allowed = {"index.html", "credits.txt", "emblem.svg", "barlow.ttf"}
    allowed.update(x + ".jpg" for x in STILLS)
    allowed.update(
        "play/index." + ext
        for ext in ["html", "png", "js", "audio.worklet.js", "audio.position.worklet.js", "wasm", "pck"]
    )
    downloads = {x[1] for x in PACKAGES}
    allowed.update(downloads)
    aliases = {
        "": "index.html",
        "play/": "play/index.html",
        "poster.jpg": "patrol-0174.jpg",
        "Zerolane-18s.mp4": "Zerolane-sector.mp4",
        "Zerolane-mobile.mp4": "Zerolane-sector-mobile.mp4",
        "Zerolane-clip.zip": "Zerolane-sector.zip",
        "download.mp4": "Zerolane-sector.mp4",
        "small.mp4": "Zerolane-sector-mobile.mp4",
        "flight.zip": "Zerolane-sector.zip",
        "zerolane.mp4": "Zerolane-sector.mp4",
        "mobile.mp4": "Zerolane-sector-mobile.mp4",
    }

    async def read(request):
        route = request.match_info["file"]
        if route == "play":
            raise web.HTTPFound(location="/play/")
        attachment = route.startswith("download/") or route in {"download.mp4", "small.mp4", "flight.zip"}
        target = route.removeprefix("download/")
        filename = aliases.get(target, target)
        if filename not in allowed or (attachment and filename not in downloads):
            raise web.HTTPNotFound()
        path = SITE / filename
        if not path.is_file():
            raise web.HTTPNotFound()
        mime = mimetypes.guess_type(filename)[0] or "application/octet-stream"
        if path.suffix in [".html", ".txt"]:
            mime += "; charset=utf-8"
        headers = {
            "Content-Type": mime,
            "Cache-Control": "private, no-cache",
            "X-Content-Type-Options": "nosniff",
        }
        if attachment:
            headers["Content-Disposition"] = f'attachment; filename="{filename}"'
        return web.FileResponse(path, headers=headers)

    app = web.Application()
    app.router.add_get("/{file:.*}", read)
    web.run_app(app, host=host, port=port, access_log=None)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--serve", action="store_true")
    cli.add_argument("--port", type=int, default=3000)
    cli.add_argument("--host", default="127.0.0.1")
    options = cli.parse_args()
    bundle()
    if options.serve:
        serve(options.host, options.port)
