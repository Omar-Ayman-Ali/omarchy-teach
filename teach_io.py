#!/usr/bin/python3
"""Stdlib-only helper for Omarchy Teach plugin: lossless images, SVG embedding, PNG export, board cleanup."""

import base64
import hashlib
import json
import mimetypes
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import urllib.parse
import xml.etree.ElementTree as ET

ALLOWED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".svg", ".gif", ".bmp"}
MIME_EXT_MAP = [
    ("image/png", ".png"),
    ("image/svg+xml", ".svg"),
    ("image/webp", ".webp"),
    ("image/jpeg", ".jpg"),
    ("image/gif", ".gif"),
]
EXT_MIME_MAP = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
    ".svg": "image/svg+xml",
    ".gif": "image/gif",
    ".bmp": "image/bmp",
}
BOARD_ID_RE = re.compile(r"^[a-z0-9_-]{1,48}$")
FILE_HREF_RE = re.compile(r'href="(file://[^"]+)"')


def emit(payload, code=0):
    sys.stdout.write(json.dumps(payload, separators=(",", ":")) + "\n")
    return code


def parse_svg_number(value):
    if not value:
        return None
    m = re.match(r"^\s*([0-9]+(?:\.[0-9]+)?)", str(value))
    if not m:
        return None
    num = float(m.group(1))
    return int(round(num)) if num > 0 else None


def detect_dimensions_stdlib(path):
    ext = os.path.splitext(path)[1].lower()
    try:
        if ext == ".png":
            with open(path, "rb") as f:
                head = f.read(24)
            if len(head) == 24 and head[:8] == b"\x89PNG\r\n\x1a\n" and head[12:16] == b"IHDR":
                w, h = struct.unpack(">II", head[16:24])
                if w > 0 and h > 0:
                    return w, h
        elif ext == ".gif":
            with open(path, "rb") as f:
                head = f.read(10)
            if len(head) == 10 and head[:6] in (b"GIF87a", b"GIF89a"):
                w, h = struct.unpack("<HH", head[6:10])
                if w > 0 and h > 0:
                    return w, h
        elif ext == ".bmp":
            with open(path, "rb") as f:
                head = f.read(26)
            if len(head) >= 26 and head[:2] == b"BM":
                w, h = struct.unpack("<ii", head[18:26])
                w, h = abs(w), abs(h)
                if w > 0 and h > 0:
                    return w, h
        elif ext in (".jpg", ".jpeg"):
            with open(path, "rb") as f:
                if f.read(2) != b"\xff\xd8":
                    return None
                while True:
                    byte = f.read(1)
                    if not byte:
                        break
                    while byte == b"\xff":
                        byte = f.read(1)
                        if not byte:
                            return None
                    marker = byte[0]
                    if marker in (0xD8, 0xD9, 0x01) or (0xD0 <= marker <= 0xD7):
                        continue
                    seg_len_bytes = f.read(2)
                    if len(seg_len_bytes) < 2:
                        break
                    seg_len = struct.unpack(">H", seg_len_bytes)[0]
                    if seg_len < 2:
                        break
                    if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                        sof = f.read(5)
                        if len(sof) == 5:
                            h, w = struct.unpack(">HH", sof[1:5])
                            if w > 0 and h > 0:
                                return w, h
                        break
                    f.seek(seg_len - 2, os.SEEK_CUR)
        elif ext == ".webp":
            with open(path, "rb") as f:
                head = f.read(30)
            if len(head) >= 30 and head[:4] == b"RIFF" and head[8:12] == b"WEBP":
                chunk = head[12:16]
                if chunk == b"VP8X" and len(head) >= 30:
                    w = 1 + int.from_bytes(head[24:27], "little")
                    h = 1 + int.from_bytes(head[27:30], "little")
                    if w > 0 and h > 0:
                        return w, h
                elif chunk == b"VP8L" and len(head) >= 25 and head[20] == 0x2F:
                    bits = struct.unpack("<I", head[21:25])[0]
                    w = (bits & 0x3FFF) + 1
                    h = ((bits >> 14) & 0x3FFF) + 1
                    if w > 0 and h > 0:
                        return w, h
                elif chunk == b"VP8 " and len(head) >= 30 and head[23:26] == b"\x9d\x01\x2a":
                    w = struct.unpack("<H", head[26:28])[0] & 0x3FFF
                    h = struct.unpack("<H", head[28:30])[0] & 0x3FFF
                    if w > 0 and h > 0:
                        return w, h
        elif ext == ".svg":
            tree = ET.parse(path)
            root = tree.getroot()
            vb = root.attrib.get("viewBox") or root.attrib.get("viewbox")
            if vb:
                parts = re.split(r"[\s,]+", vb.strip())
                if len(parts) == 4:
                    vw = parse_svg_number(parts[2])
                    vh = parse_svg_number(parts[3])
                    if vw and vh:
                        return vw, vh
            sw = parse_svg_number(root.attrib.get("width"))
            sh = parse_svg_number(root.attrib.get("height"))
            if sw and sh:
                return sw, sh
    except (OSError, ValueError, struct.error, ET.ParseError):
        pass
    return None


def detect_dimensions(path):
    dims = detect_dimensions_stdlib(path)
    if dims:
        return dims
    magick = shutil.which("magick")
    if magick:
        try:
            res = subprocess.run(
                [magick, "identify", "-format", "%w %h", path + "[0]"],
                capture_output=True,
                text=True,
                timeout=8,
            )
            if res.returncode == 0:
                parts = res.stdout.strip().split()
                if len(parts) == 2:
                    w, h = int(parts[0]), int(parts[1])
                    if w > 0 and h > 0:
                        return w, h
        except (OSError, ValueError, subprocess.TimeoutExpired):
            pass
    return 480, 320


def write_dedup_asset(assets_dir, raw_bytes, ext):
    os.makedirs(assets_dir, exist_ok=True)
    digest = hashlib.sha256(raw_bytes).hexdigest()[:16]
    dest = os.path.join(assets_dir, f"img_{digest}{ext}")
    if os.path.isfile(dest) and os.path.getsize(dest) > 0:
        return dest
    fd, tmp_path = tempfile.mkstemp(prefix=".teach_asset_", suffix=ext, dir=assets_dir)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(raw_bytes)
        os.replace(tmp_path, dest)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise
    return dest


def copy_image_to_assets(assets_dir, src_path, index=0):
    real = os.path.realpath(src_path)
    if not os.path.isfile(real):
        return None
    ext = os.path.splitext(real)[1].lower()
    if ext not in ALLOWED_EXTENSIONS:
        return None
    try:
        with open(real, "rb") as f:
            raw_bytes = f.read()
    except OSError:
        return None
    if not raw_bytes:
        return None
    dest = write_dedup_asset(assets_dir, raw_bytes, ext)
    w, h = detect_dimensions(dest)
    return {"path": dest, "w": w, "h": h}


def cmd_paste_image(args):
    if len(args) < 1:
        return emit({"ok": False, "error": "missing_assets_dir"}, 1)
    assets_dir = args[0]
    wl_paste = shutil.which("wl-paste")
    if not wl_paste:
        return emit({"ok": False, "reason": "wl_paste_missing"})
    try:
        types_res = subprocess.run([wl_paste, "--list-types"], capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return emit({"ok": False, "reason": "wl_paste_failed"})
    if types_res.returncode != 0:
        return emit({"ok": False, "reason": "no_image"})

    offered = {line.strip().lower() for line in types_res.stdout.splitlines() if line.strip()}

    for mime, ext in MIME_EXT_MAP:
        if mime in offered:
            try:
                data_res = subprocess.run(
                    [wl_paste, "--no-newline", "--type", mime],
                    capture_output=True,
                    timeout=10,
                )
            except (OSError, subprocess.TimeoutExpired):
                return emit({"ok": False, "reason": "paste_failed"})
            if data_res.returncode == 0 and data_res.stdout:
                dest = write_dedup_asset(assets_dir, data_res.stdout, ext)
                w, h = detect_dimensions(dest)
                return emit({"ok": True, "path": dest, "w": w, "h": h})

    if "text/uri-list" in offered:
        try:
            uri_res = subprocess.run(
                [wl_paste, "--no-newline", "--type", "text/uri-list"],
                capture_output=True,
                text=True,
                timeout=5,
            )
        except (OSError, subprocess.TimeoutExpired):
            return emit({"ok": False, "reason": "no_image"})
        if uri_res.returncode == 0:
            for line in uri_res.stdout.splitlines():
                raw_uri = line.strip()
                if not raw_uri or raw_uri.startswith("#"):
                    continue
                if raw_uri.startswith("file://"):
                    parsed = urllib.parse.urlparse(raw_uri)
                    local_path = urllib.parse.unquote(parsed.path)
                    imported = copy_image_to_assets(assets_dir, local_path, 0)
                    if imported:
                        return emit({"ok": True, **imported})

    return emit({"ok": False, "reason": "no_image"})


def cmd_import_image(args):
    if len(args) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    assets_dir = args[0]
    os.makedirs(assets_dir, exist_ok=True)
    images = []
    for idx, src in enumerate(args[1:]):
        item = copy_image_to_assets(assets_dir, src, idx)
        if item:
            images.append(item)
    return emit({"ok": len(images) > 0, "images": images})


def embed_file_hrefs(svg_text):
    def replace_match(match):
        raw_url = match.group(1)
        parsed = urllib.parse.urlparse(raw_url)
        local_path = urllib.parse.unquote(parsed.path)
        if not os.path.isfile(local_path):
            return match.group(0)
        ext = os.path.splitext(local_path)[1].lower()
        mime = EXT_MIME_MAP.get(ext) or mimetypes.guess_type(local_path)[0]
        if not mime or not mime.startswith("image/"):
            return match.group(0)
        try:
            with open(local_path, "rb") as f:
                raw_bytes = f.read()
        except OSError:
            return match.group(0)
        encoded = base64.b64encode(raw_bytes).decode("ascii")
        return f'href="data:{mime};base64,{encoded}"'

    return FILE_HREF_RE.sub(replace_match, svg_text)


def write_text_atomic(path, content):
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".teach_tmp_", suffix=".svg", dir=parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
        os.replace(tmp_path, path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise


def cmd_embed_svg(args):
    if len(args) < 1:
        return emit({"ok": False, "error": "missing_svg_path"}, 1)
    src_path = args[0]
    out_path = args[1] if len(args) >= 2 else src_path
    try:
        with open(src_path, "r", encoding="utf-8") as f:
            raw = f.read()
        embedded = embed_file_hrefs(raw)
        write_text_atomic(out_path, embedded)
        return emit({"ok": True, "path": out_path})
    except OSError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)


def render_embedded_svg_to_png(embedded, png_path, scale=2.0):
    tmp_svg = None
    try:
        out_dir = os.path.dirname(os.path.abspath(png_path))
        os.makedirs(out_dir, exist_ok=True)
        fd, tmp_svg = tempfile.mkstemp(prefix=".teach_render_", suffix=".svg", dir=out_dir)
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(embedded)

        rendered = False
        last_err = ""
        rsvg = shutil.which("rsvg-convert")
        if rsvg:
            res = subprocess.run(
                [rsvg, "-z", str(scale), "-o", png_path, tmp_svg],
                capture_output=True,
                text=True,
                timeout=30,
            )
            if res.returncode == 0 and os.path.isfile(png_path) and os.path.getsize(png_path) > 0:
                rendered = True
            else:
                last_err = (res.stderr or res.stdout or "rsvg-convert failed").strip()

        if not rendered:
            magick = shutil.which("magick")
            if magick:
                dpi = str(int(round(96 * scale)))
                res = subprocess.run(
                    [magick, "-density", dpi, tmp_svg, png_path],
                    capture_output=True,
                    text=True,
                    timeout=30,
                )
                if res.returncode == 0 and os.path.isfile(png_path) and os.path.getsize(png_path) > 0:
                    rendered = True
                else:
                    last_err = (res.stderr or res.stdout or "magick failed").strip()

        return rendered, last_err
    finally:
        if tmp_svg and os.path.exists(tmp_svg):
            try:
                os.unlink(tmp_svg)
            except OSError:
                pass


def cmd_export_png(args):
    remove_svg = "--remove-svg" in args
    pos = [a for a in args if a != "--remove-svg"]
    if len(pos) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    svg_path = pos[0]
    png_path = pos[1]
    scale = 2.0
    if len(pos) >= 3:
        try:
            scale = max(1.0, min(4.0, float(pos[2])))
        except ValueError:
            scale = 2.0

    try:
        with open(svg_path, "r", encoding="utf-8") as f:
            raw = f.read()
        embedded = embed_file_hrefs(raw)
        rendered, last_err = render_embedded_svg_to_png(embedded, png_path, scale)

        if remove_svg:
            try:
                os.unlink(svg_path)
            except OSError:
                pass

        if rendered:
            return emit({"ok": True, "path": png_path})
        return emit({"ok": False, "error": last_err or "no_svg_renderer"}, 1)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)


def cmd_export_stdin():
    line = sys.stdin.readline()
    if not line:
        return emit({"ok": False, "error": "empty_stdin"}, 1)
    try:
        job = json.loads(line)
    except json.JSONDecodeError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    mode = str(job.get("mode") or "svg").lower()
    out_path = str(job.get("outPath") or "")
    svg_raw = str(job.get("svg") or "")
    if not out_path or not svg_raw:
        return emit({"ok": False, "mode": mode, "error": "invalid_job"}, 1)
    try:
        scale = max(1.0, min(4.0, float(job.get("scale") or 2.0)))
    except (TypeError, ValueError):
        scale = 2.0

    try:
        embedded = embed_file_hrefs(svg_raw)
        if mode == "svg":
            write_text_atomic(out_path, embedded)
            return emit({"ok": True, "mode": "svg", "path": out_path})
        if mode == "png":
            rendered, last_err = render_embedded_svg_to_png(embedded, out_path, scale)
            if rendered:
                return emit({"ok": True, "mode": "png", "path": out_path})
            return emit({"ok": False, "mode": "png", "error": last_err or "no_svg_renderer"}, 1)
        return emit({"ok": False, "mode": mode, "error": "unknown_mode"}, 1)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return emit({"ok": False, "mode": mode, "error": str(exc)}, 1)


def cmd_delete_board_file(args):
    if len(args) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    boards_dir = args[0]
    board_id = args[1]
    if not BOARD_ID_RE.fullmatch(board_id):
        return emit({"ok": False, "error": "invalid_board_id"}, 1)
    target = os.path.join(boards_dir, board_id + ".json")
    try:
        if os.path.isfile(target):
            os.unlink(target)
        return emit({"ok": True})
    except OSError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)


def main():
    if len(sys.argv) < 2:
        return emit({"ok": False, "error": "missing_command"}, 1)
    cmd = sys.argv[1]
    rest = sys.argv[2:]
    if cmd == "paste-image":
        return cmd_paste_image(rest)
    if cmd == "import-image":
        return cmd_import_image(rest)
    if cmd == "embed-svg":
        return cmd_embed_svg(rest)
    if cmd == "export-png":
        return cmd_export_png(rest)
    if cmd == "export-stdin":
        return cmd_export_stdin()
    if cmd == "delete-board-file":
        return cmd_delete_board_file(rest)
    return emit({"ok": False, "error": "unknown_command"}, 1)


if __name__ == "__main__":
    sys.exit(main())
