#!/usr/bin/python3
"""Stdlib-only helper for Omarchy Teach plugin: lossless images, SVG embedding, PNG export, board cleanup."""

import base64
import hashlib
import json
import mimetypes
import os
import re
import selectors
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import time
import urllib.parse
import xml.etree.ElementTree as ET

MAX_IMAGE_BYTES = 20 * 1024 * 1024
MAX_CLIPBOARD_META_BYTES = 64 * 1024
MAX_SVG_INPUT_BYTES = 20 * 1024 * 1024
MAX_EMBEDDED_SVG_BYTES = 64 * 1024 * 1024
MAX_EXPORT_JOB_BYTES = 24 * 1024 * 1024
MAX_IMPORT_BATCH = 32
MAX_EMBED_REFS = 128
IO_CHUNK_BYTES = 64 * 1024


class LimitExceededError(ValueError):
    """Raised when an input, clipboard stream, or export exceeds configured byte limits."""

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


def read_file_bounded(path, max_bytes, error_code="too_large"):
    flags = os.O_RDONLY | getattr(os, "O_NONBLOCK", 0)
    fd = os.open(path, flags)
    f = None
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):
            raise OSError("not_a_regular_file")
        if st.st_size > max_bytes:
            raise LimitExceededError(error_code)
        f = os.fdopen(fd, "rb")
        fd = -1
        chunks = []
        total = 0
        while True:
            remaining = (max_bytes + 1) - total
            chunk = f.read(min(IO_CHUNK_BYTES, remaining))
            if not chunk:
                break
            chunks.append(chunk)
            total += len(chunk)
            if total > max_bytes:
                raise LimitExceededError(error_code)
        return b"".join(chunks)
    finally:
        if f is not None:
            f.close()
        elif fd >= 0:
            os.close(fd)


def read_text_bounded(path, max_bytes, error_code="export_too_large"):
    return read_file_bounded(path, max_bytes, error_code=error_code).decode("utf-8")


def _kill_and_reap(proc):
    try:
        proc.kill()
    except OSError:
        pass
    try:
        proc.wait(timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        pass


def read_stdin_line_bounded(stream, max_bytes, error_code="export_too_large"):
    # Allow max_bytes of payload plus an optional single trailing LF delimiter.
    chunks = []
    total = 0
    while True:
        remaining = (max_bytes + 2) - total
        chunk = stream.readline(min(IO_CHUNK_BYTES, remaining))
        if not chunk:
            break
        chunks.append(chunk)
        total += len(chunk)
        if chunk.endswith(b"\n"):
            if total - 1 > max_bytes:
                raise LimitExceededError(error_code)
            break
        if total > max_bytes:
            raise LimitExceededError(error_code)
    return b"".join(chunks).decode("utf-8")


def run_capture_bounded(cmd, max_bytes, timeout_s, stderr_max_bytes=0):
    stderr_target = subprocess.PIPE if stderr_max_bytes > 0 else subprocess.DEVNULL
    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=stderr_target,
    )
    sel = selectors.DefaultSelector()
    out_chunks = []
    err_chunks = []
    out_total = 0
    err_total = 0
    deadline = time.monotonic() + timeout_s
    try:
        stdout_fd = proc.stdout.fileno()
        os.set_blocking(stdout_fd, False)
        sel.register(stdout_fd, selectors.EVENT_READ, "stdout")
        if proc.stderr is not None:
            stderr_fd = proc.stderr.fileno()
            os.set_blocking(stderr_fd, False)
            sel.register(stderr_fd, selectors.EVENT_READ, "stderr")

        while sel.get_map():
            remaining_t = deadline - time.monotonic()
            if remaining_t <= 0:
                _kill_and_reap(proc)
                return None, b"", "timeout", b""
            events = sel.select(timeout=remaining_t)
            if not events:
                _kill_and_reap(proc)
                return None, b"", "timeout", b""
            for key, _mask in events:
                is_stdout = key.data == "stdout"
                cap = max_bytes if is_stdout else stderr_max_bytes
                while True:
                    cur_total = out_total if is_stdout else err_total
                    to_read = min(IO_CHUNK_BYTES, (cap + 1) - cur_total)
                    if to_read <= 0:
                        to_read = IO_CHUNK_BYTES
                    try:
                        chunk = os.read(key.fd, to_read)
                    except BlockingIOError:
                        break
                    except InterruptedError:
                        continue
                    if not chunk:
                        sel.unregister(key.fd)
                        break
                    if is_stdout:
                        out_chunks.append(chunk)
                        out_total += len(chunk)
                        if out_total > max_bytes:
                            _kill_and_reap(proc)
                            return None, b"", "too_large", b"".join(err_chunks)[:stderr_max_bytes]
                    else:
                        if err_total < stderr_max_bytes:
                            keep = chunk[:stderr_max_bytes - err_total]
                            err_chunks.append(keep)
                            err_total += len(keep)
        wait_timeout = max(0.5, deadline - time.monotonic())
        try:
            rc = proc.wait(timeout=wait_timeout)
        except subprocess.TimeoutExpired:
            _kill_and_reap(proc)
            return None, b"", "timeout", b"".join(err_chunks)[:stderr_max_bytes]
        return rc, b"".join(out_chunks), "", b"".join(err_chunks)[:stderr_max_bytes]
    finally:
        sel.close()
        if proc.stdout is not None:
            proc.stdout.close()
        if proc.stderr is not None:
            proc.stderr.close()
        if proc.poll() is None:
            _kill_and_reap(proc)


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
            svg_bytes = read_file_bounded(path, MAX_SVG_INPUT_BYTES, error_code="image_too_large")
            root = ET.fromstring(svg_bytes)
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
            rc, out_raw, err_kind, _stderr = run_capture_bounded(
                [magick, "identify", "-format", "%w %h", path + "[0]"],
                4096,
                8,
            )
            if err_kind == "" and rc == 0:
                parts = out_raw.decode("utf-8", errors="replace").strip().split()
                if len(parts) == 2:
                    w, h = int(parts[0]), int(parts[1])
                    if w > 0 and h > 0:
                        return w, h
        except (OSError, ValueError):
            pass
    return 480, 320


def write_dedup_asset(assets_dir, raw_bytes, ext):
    if len(raw_bytes) > MAX_IMAGE_BYTES:
        raise LimitExceededError("image_too_large")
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
        return None, ""
    ext = os.path.splitext(real)[1].lower()
    if ext not in ALLOWED_EXTENSIONS:
        return None, ""
    try:
        raw_bytes = read_file_bounded(real, MAX_IMAGE_BYTES, error_code="image_too_large")
    except LimitExceededError:
        return None, "image_too_large"
    except OSError:
        return None, ""
    if not raw_bytes:
        return None, ""
    dest = write_dedup_asset(assets_dir, raw_bytes, ext)
    w, h = detect_dimensions(dest)
    return {"path": dest, "w": w, "h": h}, ""


def cmd_paste_image(args):
    if len(args) < 1:
        return emit({"ok": False, "error": "missing_assets_dir"}, 1)
    assets_dir = args[0]
    wl_paste = shutil.which("wl-paste")
    if not wl_paste:
        return emit({"ok": False, "reason": "wl_paste_missing"})
    try:
        types_rc, types_raw, types_err, _ = run_capture_bounded(
            [wl_paste, "--list-types"], MAX_CLIPBOARD_META_BYTES, 5
        )
    except OSError:
        return emit({"ok": False, "reason": "wl_paste_failed"})
    if types_err == "too_large":
        return emit({"ok": False, "reason": "clipboard_too_large"})
    if types_err == "timeout":
        return emit({"ok": False, "reason": "wl_paste_failed"})
    if types_rc != 0:
        return emit({"ok": False, "reason": "no_image"})

    types_text = types_raw.decode("utf-8", errors="replace")
    offered = {line.strip().lower() for line in types_text.splitlines() if line.strip()}

    for mime, ext in MIME_EXT_MAP:
        if mime in offered:
            try:
                data_rc, data_raw, data_err, _ = run_capture_bounded(
                    [wl_paste, "--no-newline", "--type", mime], MAX_IMAGE_BYTES, 10
                )
            except OSError:
                return emit({"ok": False, "reason": "paste_failed"})
            if data_err == "too_large":
                return emit({"ok": False, "reason": "image_too_large"})
            if data_err == "timeout":
                return emit({"ok": False, "reason": "paste_failed"})
            if data_rc == 0 and data_raw:
                try:
                    dest = write_dedup_asset(assets_dir, data_raw, ext)
                except LimitExceededError:
                    return emit({"ok": False, "reason": "image_too_large"})
                w, h = detect_dimensions(dest)
                return emit({"ok": True, "path": dest, "w": w, "h": h})

    if "text/uri-list" in offered:
        try:
            uri_rc, uri_raw, uri_err, _ = run_capture_bounded(
                [wl_paste, "--no-newline", "--type", "text/uri-list"], MAX_CLIPBOARD_META_BYTES, 5
            )
        except OSError:
            return emit({"ok": False, "reason": "no_image"})
        if uri_err == "too_large":
            return emit({"ok": False, "reason": "clipboard_too_large"})
        if uri_err == "timeout":
            return emit({"ok": False, "reason": "no_image"})
        if uri_rc == 0:
            saw_too_large = False
            uri_text = uri_raw.decode("utf-8", errors="replace")
            for line in uri_text.splitlines():
                raw_uri = line.strip()
                if not raw_uri or raw_uri.startswith("#"):
                    continue
                if raw_uri.startswith("file://"):
                    parsed = urllib.parse.urlparse(raw_uri)
                    if parsed.netloc not in ("", "localhost"):
                        continue
                    local_path = urllib.parse.unquote(parsed.path)
                    imported, err = copy_image_to_assets(assets_dir, local_path, 0)
                    if imported:
                        return emit({"ok": True, **imported})
                    if err == "image_too_large":
                        saw_too_large = True
            if saw_too_large:
                return emit({"ok": False, "reason": "image_too_large"})

    return emit({"ok": False, "reason": "no_image"})


def cmd_import_image(args):
    if len(args) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    assets_dir = args[0]
    os.makedirs(assets_dir, exist_ok=True)
    candidates = args[1:]
    skipped_limit = max(0, len(candidates) - MAX_IMPORT_BATCH)
    images = []
    skipped_too_large = 0
    for idx, src in enumerate(candidates[:MAX_IMPORT_BATCH]):
        item, err = copy_image_to_assets(assets_dir, src, idx)
        if item:
            images.append(item)
        elif err == "image_too_large":
            skipped_too_large += 1
    payload = {"ok": len(images) > 0, "images": images}
    if skipped_too_large > 0:
        payload["skippedTooLarge"] = skipped_too_large
    if skipped_limit > 0:
        payload["skippedLimit"] = skipped_limit
    if len(images) == 0 and skipped_too_large > 0:
        payload["reason"] = "image_too_large"
    return emit(payload)


def embed_file_hrefs(svg_text):
    chunks = []
    total_bytes = 0
    pos = 0
    ref_count = 0
    encoded_cache = {}

    def append_chunk(text_piece):
        nonlocal total_bytes
        piece_bytes = len(text_piece.encode("utf-8"))
        if total_bytes + piece_bytes > MAX_EMBEDDED_SVG_BYTES:
            raise LimitExceededError("export_too_large")
        chunks.append(text_piece)
        total_bytes += piece_bytes

    for match in FILE_HREF_RE.finditer(svg_text):
        append_chunk(svg_text[pos:match.start()])
        pos = match.end()

        ref_count += 1
        if ref_count > MAX_EMBED_REFS:
            raise LimitExceededError("export_too_large")

        raw_url = match.group(1)
        parsed = urllib.parse.urlparse(raw_url)
        if parsed.netloc not in ("", "localhost"):
            append_chunk(match.group(0))
            continue
        local_path = urllib.parse.unquote(parsed.path)
        if not os.path.isabs(local_path) or "\x00" in local_path or not os.path.isfile(local_path):
            append_chunk(match.group(0))
            continue
        ext = os.path.splitext(local_path)[1].lower()
        mime = EXT_MIME_MAP.get(ext) or mimetypes.guess_type(local_path)[0]
        if not mime or not mime.startswith("image/"):
            append_chunk(match.group(0))
            continue
        real_path = os.path.realpath(local_path)
        cached = encoded_cache.get(real_path)
        if cached is not None:
            append_chunk(cached)
            continue
        prefix = f'href="data:{mime};base64,'
        suffix = '"'
        overhead = len(prefix.encode("utf-8")) + len(suffix.encode("utf-8"))
        remaining_out = MAX_EMBEDDED_SVG_BYTES - total_bytes
        if remaining_out <= overhead:
            raise LimitExceededError("export_too_large")
        max_raw_for_remaining = ((remaining_out - overhead) // 4) * 3
        if max_raw_for_remaining <= 0:
            raise LimitExceededError("export_too_large")
        per_file_cap = min(MAX_IMAGE_BYTES, max_raw_for_remaining)
        try:
            raw_bytes = read_file_bounded(real_path, per_file_cap, error_code="image_too_large")
        except LimitExceededError as exc:
            if per_file_cap < MAX_IMAGE_BYTES:
                raise LimitExceededError("export_too_large") from exc
            raise LimitExceededError("image_too_large") from exc
        except OSError:
            append_chunk(match.group(0))
            continue
        data_attr = prefix + base64.b64encode(raw_bytes).decode("ascii") + suffix
        encoded_cache[real_path] = data_attr
        append_chunk(data_attr)

    append_chunk(svg_text[pos:])
    return "".join(chunks)


def write_text_atomic(path, content):
    encoded = content.encode("utf-8")
    if len(encoded) > MAX_EMBEDDED_SVG_BYTES:
        raise LimitExceededError("export_too_large")
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".teach_tmp_", suffix=".svg", dir=parent)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(encoded)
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
        raw = read_text_bounded(src_path, MAX_SVG_INPUT_BYTES, error_code="export_too_large")
        embedded = embed_file_hrefs(raw)
        write_text_atomic(out_path, embedded)
        return emit({"ok": True, "path": out_path})
    except LimitExceededError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    except (OSError, UnicodeDecodeError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)


def render_embedded_svg_to_png(embedded, png_path, scale=2.0):
    encoded = embedded.encode("utf-8")
    if len(encoded) > MAX_EMBEDDED_SVG_BYTES:
        raise LimitExceededError("export_too_large")
    tmp_svg = None
    try:
        out_dir = os.path.dirname(os.path.abspath(png_path))
        os.makedirs(out_dir, exist_ok=True)
        fd, tmp_svg = tempfile.mkstemp(prefix=".teach_render_", suffix=".svg", dir=out_dir)
        with os.fdopen(fd, "wb") as f:
            f.write(encoded)

        rendered = False
        last_err = ""
        rsvg = shutil.which("rsvg-convert")
        if rsvg:
            rc, out_raw, err_kind, err_raw = run_capture_bounded(
                [rsvg, "-z", str(scale), "-o", png_path, tmp_svg],
                65536,
                30,
                stderr_max_bytes=4096,
            )
            if err_kind == "" and rc == 0 and os.path.isfile(png_path) and os.path.getsize(png_path) > 0:
                rendered = True
            else:
                detail = (err_raw or out_raw).decode("utf-8", errors="replace").strip()
                last_err = detail or err_kind or "rsvg-convert failed"

        if not rendered:
            magick = shutil.which("magick")
            if magick:
                dpi = str(int(round(96 * scale)))
                rc, out_raw, err_kind, err_raw = run_capture_bounded(
                    [magick, "-density", dpi, tmp_svg, png_path],
                    65536,
                    30,
                    stderr_max_bytes=4096,
                )
                if err_kind == "" and rc == 0 and os.path.isfile(png_path) and os.path.getsize(png_path) > 0:
                    rendered = True
                else:
                    detail = (err_raw or out_raw).decode("utf-8", errors="replace").strip()
                    last_err = detail or err_kind or "magick failed"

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
        raw = read_text_bounded(svg_path, MAX_SVG_INPUT_BYTES, error_code="export_too_large")
        embedded = embed_file_hrefs(raw)
        rendered, last_err = render_embedded_svg_to_png(embedded, png_path, scale)

        if rendered:
            return emit({"ok": True, "path": png_path})
        return emit({"ok": False, "error": last_err or "no_svg_renderer"}, 1)
    except LimitExceededError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    except (OSError, UnicodeDecodeError, subprocess.TimeoutExpired) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    finally:
        if remove_svg:
            try:
                os.unlink(svg_path)
            except OSError:
                pass


def cmd_export_stdin():
    try:
        line = read_stdin_line_bounded(sys.stdin.buffer, MAX_EXPORT_JOB_BYTES, error_code="export_too_large")
    except LimitExceededError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    except (OSError, UnicodeDecodeError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    if not line:
        return emit({"ok": False, "error": "empty_stdin"}, 1)
    try:
        job = json.loads(line)
    except json.JSONDecodeError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    if not isinstance(job, dict):
        return emit({"ok": False, "error": "invalid_job"}, 1)
    mode = str(job.get("mode") or "svg").lower()
    out_path = str(job.get("outPath") or "")
    svg_raw = str(job.get("svg") or "")
    if not out_path or not svg_raw:
        return emit({"ok": False, "mode": mode, "error": "invalid_job"}, 1)
    if len(svg_raw.encode("utf-8")) > MAX_SVG_INPUT_BYTES:
        return emit({"ok": False, "mode": mode, "error": "export_too_large"}, 1)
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
    except LimitExceededError as exc:
        return emit({"ok": False, "mode": mode, "error": str(exc)}, 1)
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
