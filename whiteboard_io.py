#!/usr/bin/python3
"""Stdlib-only helper for omarchy-whiteboard plugin: lossless images, SVG embedding, PNG export, board cleanup."""

import base64
import hashlib
import html
import io
import json
import math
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
MAX_RENDER_SIDE_PX = 16384
MAX_RENDER_PIXELS = 100_000_000
IO_CHUNK_BYTES = 64 * 1024

ERR_IMAGE_TOO_LARGE = "image_too_large"
ERR_EXPORT_TOO_LARGE = "export_too_large"
ERR_CLIPBOARD_TOO_LARGE = "clipboard_too_large"
ERR_TOO_LARGE = "too_large"
ERR_TIMEOUT = "timeout"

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
EXT_IMAGEMAGICK_CODER = {
    ".png": "png",
    ".jpg": "jpeg",
    ".jpeg": "jpeg",
    ".webp": "webp",
    ".gif": "gif",
    ".bmp": "bmp",
}
BOARD_ID_RE = re.compile(r"^[a-z0-9_-]{1,48}$")
RESERVED_IDS = frozenset({"constructor", "prototype", "__proto__", "tostring", "valueof", "hasownproperty"})
FILE_HREF_RE = re.compile(r'href="((?:file://)[^"]+)"')
SVG_DTD_RE = re.compile(rb"<!\s*(?:doctype|entity)\b", re.IGNORECASE)
EXTERNAL_REF_RE = re.compile(r'(?:href|xlink:href)\s*=\s*["\'](?!data:|#)', re.IGNORECASE)


class LimitExceededError(ValueError):
    """Raised when an input, clipboard stream, or export exceeds configured byte or pixel limits."""


def emit(payload, code=0):
    sys.stdout.write(json.dumps(payload, separators=(",", ":")) + "\n")
    return code


def default_state_dir():
    return os.path.realpath(os.path.join(os.path.expanduser("~"), ".local", "state", "omarchy-teach"))


def default_assets_dir():
    return os.path.join(default_state_dir(), "assets")


def default_boards_dir():
    return os.path.join(default_state_dir(), "boards")


def default_export_dir():
    return os.path.realpath(os.path.join(os.path.expanduser("~"), "Pictures", "omarchy-whiteboard"))


def is_valid_abs_path(path):
    return isinstance(path, str) and bool(path) and os.path.isabs(path) and "\x00" not in path


def is_within_dir(candidate_path, root_dir):
    if not is_valid_abs_path(candidate_path) or not is_valid_abs_path(root_dir):
        return False
    real_root = os.path.realpath(root_dir)
    real_parent = os.path.realpath(os.path.dirname(candidate_path))
    real_candidate = os.path.join(real_parent, os.path.basename(candidate_path))
    try:
        return os.path.commonpath([real_root, real_candidate]) == real_root
    except ValueError:
        return False


def ensure_contained_dir(path, allowed_root):
    if not is_valid_abs_path(path):
        raise ValueError("invalid_path")
    real_path = os.path.realpath(path)
    real_root = os.path.realpath(allowed_root)
    if real_path != real_root:
        try:
            if os.path.commonpath([real_root, real_path]) != real_root:
                raise ValueError("path_outside_allowed_dir")
        except ValueError as exc:
            raise ValueError("path_outside_allowed_dir") from exc
    return real_path


def ensure_contained_file(path, allowed_root, allowed_exts=None):
    if not is_valid_abs_path(path):
        raise ValueError("invalid_path")
    base = os.path.basename(path)
    if not base or base in (".", ".."):
        raise ValueError("invalid_path")
    if allowed_exts is not None:
        ext = os.path.splitext(base)[1].lower()
        if ext not in allowed_exts:
            raise ValueError("invalid_extension")
    real_root = os.path.realpath(allowed_root)
    real_parent = os.path.realpath(os.path.dirname(path))
    try:
        if os.path.commonpath([real_root, real_parent]) != real_root:
            raise ValueError("path_outside_allowed_dir")
    except ValueError as exc:
        raise ValueError("path_outside_allowed_dir") from exc
    return os.path.join(real_parent, base)


def open_regular_nofollow(path):
    flags = os.O_RDONLY | getattr(os, "O_NONBLOCK", 0) | getattr(os, "O_NOFOLLOW", 0)
    fd = os.open(path, flags)
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):
            raise OSError("not_a_regular_file")
        return fd, st
    except Exception:
        os.close(fd)
        raise


def read_fd_bounded(fd, max_bytes, error_code=ERR_TOO_LARGE, known_size=None):
    if known_size is not None and known_size > max_bytes:
        os.close(fd)
        raise LimitExceededError(error_code)
    f = os.fdopen(fd, "rb")
    try:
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
        f.close()


def read_file_bounded(path, max_bytes, error_code=ERR_TOO_LARGE, follow_symlinks=False):
    if follow_symlinks:
        flags = os.O_RDONLY | getattr(os, "O_NONBLOCK", 0)
        fd = os.open(path, flags)
        try:
            st = os.fstat(fd)
            if not stat.S_ISREG(st.st_mode):
                raise OSError("not_a_regular_file")
        except Exception:
            os.close(fd)
            raise
    else:
        fd, st = open_regular_nofollow(path)
    return read_fd_bounded(fd, max_bytes, error_code=error_code, known_size=st.st_size)


def read_stdin_line_bounded(stream, max_bytes, error_code=ERR_EXPORT_TOO_LARGE):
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


def _kill_and_reap(proc):
    try:
        proc.kill()
    except OSError:
        pass
    try:
        proc.wait(timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        pass


def run_capture_bounded(cmd, max_bytes, timeout_s, stderr_max_bytes=0, cwd=None):
    stderr_target = subprocess.PIPE if stderr_max_bytes > 0 else subprocess.DEVNULL
    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=stderr_target,
        cwd=cwd,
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
                return None, b"", ERR_TIMEOUT, b""
            events = sel.select(timeout=remaining_t)
            if not events:
                _kill_and_reap(proc)
                return None, b"", ERR_TIMEOUT, b""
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
                            return None, b"", ERR_TOO_LARGE, b"".join(err_chunks)[:stderr_max_bytes]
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
            return None, b"", ERR_TIMEOUT, b"".join(err_chunks)[:stderr_max_bytes]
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
    return int(round(num)) if math.isfinite(num) and num > 0 else None


def parse_svg_root_dimensions(svg_bytes):
    if SVG_DTD_RE.search(svg_bytes):
        return None
    try:
        for _event, elem in ET.iterparse(io.BytesIO(svg_bytes), events=("start",)):
            vb = elem.attrib.get("viewBox") or elem.attrib.get("viewbox")
            if vb:
                parts = re.split(r"[\s,]+", vb.strip())
                if len(parts) == 4:
                    vw = parse_svg_number(parts[2])
                    vh = parse_svg_number(parts[3])
                    if vw and vh:
                        return vw, vh
            sw = parse_svg_number(elem.attrib.get("width"))
            sh = parse_svg_number(elem.attrib.get("height"))
            if sw and sh:
                return sw, sh
            break
    except (ValueError, ET.ParseError):
        return None
    return None


def validate_svg_safe_for_render(svg_bytes, scale=1.0):
    if SVG_DTD_RE.search(svg_bytes):
        raise ValueError("unsafe_svg_dtd")
    try:
        text = svg_bytes.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise ValueError("invalid_utf8") from exc
    if EXTERNAL_REF_RE.search(text):
        raise ValueError("unsafe_svg_ref")
    dims = parse_svg_root_dimensions(svg_bytes)
    if dims:
        w, h = dims
        scaled_w = math.ceil(w * scale)
        scaled_h = math.ceil(h * scale)
        if scaled_w > MAX_RENDER_SIDE_PX or scaled_h > MAX_RENDER_SIDE_PX or (scaled_w * scaled_h) > MAX_RENDER_PIXELS:
            raise LimitExceededError(ERR_EXPORT_TOO_LARGE)


def detect_dimensions_stdlib(path):
    ext = os.path.splitext(path)[1].lower()
    try:
        if ext == ".svg":
            svg_bytes = read_file_bounded(path, MAX_SVG_INPUT_BYTES, error_code=ERR_IMAGE_TOO_LARGE)
            return parse_svg_root_dimensions(svg_bytes)

        fd, _st = open_regular_nofollow(path)
        with os.fdopen(fd, "rb") as f:
            if ext == ".png":
                head = f.read(24)
                if len(head) == 24 and head[:8] == b"\x89PNG\r\n\x1a\n" and head[12:16] == b"IHDR":
                    w, h = struct.unpack(">II", head[16:24])
                    if w > 0 and h > 0:
                        return w, h
            elif ext == ".gif":
                head = f.read(10)
                if len(head) == 10 and head[:6] in (b"GIF87a", b"GIF89a"):
                    w, h = struct.unpack("<HH", head[6:10])
                    if w > 0 and h > 0:
                        return w, h
            elif ext == ".bmp":
                head = f.read(26)
                if len(head) >= 26 and head[:2] == b"BM":
                    w, h = struct.unpack("<ii", head[18:26])
                    w, h = abs(w), abs(h)
                    if w > 0 and h > 0:
                        return w, h
            elif ext in (".jpg", ".jpeg"):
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
    except (OSError, ValueError, struct.error):
        pass
    return None


def detect_dimensions(path):
    dims = detect_dimensions_stdlib(path)
    if dims:
        return dims
    ext = os.path.splitext(path)[1].lower()
    coder = EXT_IMAGEMAGICK_CODER.get(ext)
    magick = shutil.which("magick")
    if magick and coder:
        try:
            with tempfile.TemporaryDirectory(prefix="whiteboard_id_") as tmp_dir:
                rc, out_raw, err_kind, _stderr = run_capture_bounded(
                    [magick, "identify", "-format", "%w %h", "--", f"{coder}:{path}[0]"],
                    4096,
                    8,
                    cwd=tmp_dir,
                )
                if err_kind == "" and rc == 0:
                    parts = out_raw.decode("utf-8", errors="replace").strip().split()
                    if len(parts) == 2:
                        w, h = int(parts[0]), int(parts[1])
                        if 0 < w <= MAX_RENDER_SIDE_PX and 0 < h <= MAX_RENDER_SIDE_PX:
                            return w, h
        except (OSError, ValueError):
            pass
    return 480, 320


def write_dedup_asset(assets_dir, raw_bytes, ext):
    if len(raw_bytes) > MAX_IMAGE_BYTES:
        raise LimitExceededError(ERR_IMAGE_TOO_LARGE)
    if ext not in ALLOWED_EXTENSIONS:
        raise ValueError("invalid_extension")
    os.makedirs(assets_dir, exist_ok=True)
    digest = hashlib.sha256(raw_bytes).hexdigest()[:16]
    dest = os.path.join(assets_dir, f"img_{digest}{ext}")
    try:
        st = os.lstat(dest)
        if stat.S_ISREG(st.st_mode) and st.st_size > 0:
            return dest
        if stat.S_ISLNK(st.st_mode):
            raise OSError("refusing_symlink_destination")
    except FileNotFoundError:
        pass
    fd, tmp_path = tempfile.mkstemp(prefix=".whiteboard_asset_", suffix=ext, dir=assets_dir)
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


def copy_image_to_assets(assets_dir, src_path):
    if not is_valid_abs_path(src_path):
        return None, ""
    ext = os.path.splitext(src_path)[1].lower()
    if ext not in ALLOWED_EXTENSIONS:
        return None, ""
    try:
        raw_bytes = read_file_bounded(src_path, MAX_IMAGE_BYTES, error_code=ERR_IMAGE_TOO_LARGE, follow_symlinks=False)
    except LimitExceededError:
        return None, ERR_IMAGE_TOO_LARGE
    except (OSError, ValueError):
        return None, ""
    if not raw_bytes:
        return None, ""
    if ext == ".svg" and SVG_DTD_RE.search(raw_bytes):
        return None, "unsafe_svg_dtd"
    dest = write_dedup_asset(assets_dir, raw_bytes, ext)
    w, h = detect_dimensions(dest)
    return {"path": dest, "w": w, "h": h}, ""


def _run_wl_paste(wl_paste, args, max_bytes, timeout_s, overflow_reason, fail_reason):
    try:
        rc, raw, err_kind, _ = run_capture_bounded([wl_paste, *args], max_bytes, timeout_s)
    except OSError:
        return None, b"", fail_reason
    if err_kind == ERR_TOO_LARGE:
        return None, b"", overflow_reason
    if err_kind == ERR_TIMEOUT:
        return None, b"", fail_reason
    return rc, raw, ""


def cmd_paste_image(args):
    if len(args) < 1:
        return emit({"ok": False, "error": "missing_assets_dir"}, 1)
    try:
        assets_dir = ensure_contained_dir(args[0], default_assets_dir())
    except ValueError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    wl_paste = shutil.which("wl-paste")
    if not wl_paste:
        return emit({"ok": False, "reason": "wl_paste_missing"})

    types_rc, types_raw, types_err = _run_wl_paste(
        wl_paste, ["--list-types"], MAX_CLIPBOARD_META_BYTES, 5, ERR_CLIPBOARD_TOO_LARGE, "wl_paste_failed"
    )
    if types_err:
        return emit({"ok": False, "reason": types_err})
    if types_rc != 0:
        return emit({"ok": False, "reason": "no_image"})

    offered = {line.strip().lower() for line in types_raw.decode("utf-8", errors="replace").splitlines() if line.strip()}

    for mime, ext in MIME_EXT_MAP:
        if mime in offered:
            data_rc, data_raw, data_err = _run_wl_paste(
                wl_paste, ["--no-newline", "--type", mime], MAX_IMAGE_BYTES, 10, ERR_IMAGE_TOO_LARGE, "paste_failed"
            )
            if data_err:
                return emit({"ok": False, "reason": data_err})
            if data_rc == 0 and data_raw:
                if ext == ".svg" and SVG_DTD_RE.search(data_raw):
                    return emit({"ok": False, "reason": "unsafe_svg_dtd"})
                try:
                    dest = write_dedup_asset(assets_dir, data_raw, ext)
                except LimitExceededError:
                    return emit({"ok": False, "reason": ERR_IMAGE_TOO_LARGE})
                except (OSError, ValueError) as exc:
                    return emit({"ok": False, "error": str(exc)}, 1)
                w, h = detect_dimensions(dest)
                return emit({"ok": True, "path": dest, "w": w, "h": h})

    if "text/uri-list" in offered:
        uri_rc, uri_raw, uri_err = _run_wl_paste(
            wl_paste, ["--no-newline", "--type", "text/uri-list"], MAX_CLIPBOARD_META_BYTES, 5, ERR_CLIPBOARD_TOO_LARGE, "no_image"
        )
        if uri_err:
            return emit({"ok": False, "reason": uri_err})
        if uri_rc == 0:
            saw_too_large = False
            for line in uri_raw.decode("utf-8", errors="replace").splitlines():
                raw_uri = line.strip()
                if not raw_uri or raw_uri.startswith("#"):
                    continue
                if raw_uri.startswith("file://"):
                    parsed = urllib.parse.urlparse(raw_uri)
                    if parsed.netloc not in ("", "localhost"):
                        continue
                    local_path = urllib.parse.unquote(parsed.path)
                    if "\x00" in local_path:
                        continue
                    try:
                        imported, err = copy_image_to_assets(assets_dir, local_path)
                    except (OSError, ValueError):
                        return emit({"ok": False, "reason": "paste_failed"})
                    if imported:
                        return emit({"ok": True, **imported})
                    if err == ERR_IMAGE_TOO_LARGE:
                        saw_too_large = True
            if saw_too_large:
                return emit({"ok": False, "reason": ERR_IMAGE_TOO_LARGE})

    return emit({"ok": False, "reason": "no_image"})


def cmd_import_image(args):
    if len(args) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    try:
        assets_dir = ensure_contained_dir(args[0], default_assets_dir())
        os.makedirs(assets_dir, exist_ok=True)
    except (OSError, ValueError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    candidates = args[1:]
    skipped_limit = max(0, len(candidates) - MAX_IMPORT_BATCH)
    images = []
    skipped_too_large = 0
    for src in candidates[:MAX_IMPORT_BATCH]:
        try:
            item, err = copy_image_to_assets(assets_dir, src)
        except (OSError, ValueError) as exc:
            return emit({"ok": False, "error": str(exc)}, 1)
        if item:
            images.append(item)
        elif err == ERR_IMAGE_TOO_LARGE:
            skipped_too_large += 1
    payload = {"ok": len(images) > 0, "images": images}
    if skipped_too_large > 0:
        payload["skippedTooLarge"] = skipped_too_large
    if skipped_limit > 0:
        payload["skippedLimit"] = skipped_limit
    if len(images) == 0 and skipped_too_large > 0:
        payload["reason"] = ERR_IMAGE_TOO_LARGE
    return emit(payload)


def embed_file_hrefs(svg_text, allowed_assets_dir=None):
    assets_root = os.path.realpath(allowed_assets_dir) if allowed_assets_dir else default_assets_dir()
    chunks = []
    total_bytes = 0
    pos = 0
    ref_count = 0
    encoded_cache = {}

    def append_chunk(text_piece):
        nonlocal total_bytes
        piece_bytes = len(text_piece.encode("utf-8"))
        if total_bytes + piece_bytes > MAX_EMBEDDED_SVG_BYTES:
            raise LimitExceededError(ERR_EXPORT_TOO_LARGE)
        chunks.append(text_piece)
        total_bytes += piece_bytes

    for match in FILE_HREF_RE.finditer(svg_text):
        append_chunk(svg_text[pos:match.start()])
        pos = match.end()

        ref_count += 1
        if ref_count > MAX_EMBED_REFS:
            raise LimitExceededError(ERR_EXPORT_TOO_LARGE)

        raw_url = html.unescape(match.group(1))
        parsed = urllib.parse.urlparse(raw_url)
        if parsed.netloc not in ("", "localhost"):
            append_chunk(match.group(0))
            continue
        local_path = urllib.parse.unquote(parsed.path)
        try:
            contained_path = ensure_contained_file(local_path, assets_root, ALLOWED_EXTENSIONS)
        except ValueError:
            append_chunk(match.group(0))
            continue
        ext = os.path.splitext(contained_path)[1].lower()
        mime = EXT_MIME_MAP.get(ext)
        if not mime:
            append_chunk(match.group(0))
            continue
        cached = encoded_cache.get(contained_path)
        if cached is not None:
            append_chunk(cached)
            continue
        prefix = f'href="data:{mime};base64,'
        suffix = '"'
        overhead = len(prefix.encode("utf-8")) + len(suffix.encode("utf-8"))
        remaining_out = MAX_EMBEDDED_SVG_BYTES - total_bytes
        if remaining_out <= overhead:
            raise LimitExceededError(ERR_EXPORT_TOO_LARGE)
        max_raw_for_remaining = ((remaining_out - overhead) // 4) * 3
        if max_raw_for_remaining <= 0:
            raise LimitExceededError(ERR_EXPORT_TOO_LARGE)
        per_file_cap = min(MAX_IMAGE_BYTES, max_raw_for_remaining)
        cap_error = ERR_EXPORT_TOO_LARGE if per_file_cap < MAX_IMAGE_BYTES else ERR_IMAGE_TOO_LARGE
        try:
            raw_bytes = read_file_bounded(contained_path, per_file_cap, error_code=cap_error, follow_symlinks=False)
        except LimitExceededError:
            raise
        except OSError:
            append_chunk(match.group(0))
            continue
        data_attr = prefix + base64.b64encode(raw_bytes).decode("ascii") + suffix
        encoded_cache[contained_path] = data_attr
        append_chunk(data_attr)

    append_chunk(svg_text[pos:])
    return "".join(chunks)


def write_bytes_atomic_nofollow(path, encoded, suffix=".tmp"):
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, exist_ok=True)
    # Refuse overwriting an existing symlink target
    try:
        st = os.lstat(path)
        if stat.S_ISLNK(st.st_mode) or not stat.S_ISREG(st.st_mode):
            raise OSError("refusing_non_regular_destination")
    except FileNotFoundError:
        pass
    fd, tmp_path = tempfile.mkstemp(prefix=".whiteboard_tmp_", suffix=suffix, dir=parent)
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


def write_text_atomic(path, content):
    encoded = content.encode("utf-8")
    if len(encoded) > MAX_EMBEDDED_SVG_BYTES:
        raise LimitExceededError(ERR_EXPORT_TOO_LARGE)
    write_bytes_atomic_nofollow(path, encoded, suffix=".svg")


def _parse_safe_scale(value):
    try:
        scale = float(value)
    except (TypeError, ValueError):
        return 2.0
    if not math.isfinite(scale):
        return 2.0
    return max(1.0, min(4.0, scale))


def render_embedded_svg_to_png(embedded, png_path, scale=2.0):
    encoded = embedded.encode("utf-8")
    if len(encoded) > MAX_EMBEDDED_SVG_BYTES:
        raise LimitExceededError(ERR_EXPORT_TOO_LARGE)
    safe_scale = _parse_safe_scale(scale)
    validate_svg_safe_for_render(encoded, safe_scale)

    out_dir = os.path.dirname(os.path.abspath(png_path))
    os.makedirs(out_dir, exist_ok=True)
    try:
        st = os.lstat(png_path)
        if stat.S_ISLNK(st.st_mode) or not stat.S_ISREG(st.st_mode):
            raise OSError("refusing_non_regular_destination")
    except FileNotFoundError:
        pass

    tmp_out_fd, tmp_out_png = tempfile.mkstemp(prefix=".whiteboard_out_", suffix=".png", dir=out_dir)
    os.close(tmp_out_fd)
    try:
        with tempfile.TemporaryDirectory(prefix="whiteboard_render_") as work_dir:
            tmp_svg = os.path.join(work_dir, "board.svg")
            with open(tmp_svg, "wb") as f:
                f.write(encoded)

            rendered = False
            last_err = ""
            rsvg = shutil.which("rsvg-convert")
            if rsvg:
                rc, out_raw, err_kind, err_raw = run_capture_bounded(
                    [rsvg, "-z", f"{safe_scale:.2f}", "-o", tmp_out_png, "--", tmp_svg],
                    65536,
                    30,
                    stderr_max_bytes=4096,
                    cwd=work_dir,
                )
                if err_kind == "" and rc == 0 and os.path.isfile(tmp_out_png) and os.path.getsize(tmp_out_png) > 0:
                    rendered = True
                else:
                    detail = (err_raw or out_raw).decode("utf-8", errors="replace").strip()
                    last_err = detail or err_kind or "rsvg-convert failed"

            if not rendered:
                magick = shutil.which("magick")
                if magick:
                    dpi = str(int(round(96 * safe_scale)))
                    rc, out_raw, err_kind, err_raw = run_capture_bounded(
                        [magick, "-density", dpi, "--", f"svg:{tmp_svg}", f"png:{tmp_out_png}"],
                        65536,
                        30,
                        stderr_max_bytes=4096,
                        cwd=work_dir,
                    )
                    if err_kind == "" and rc == 0 and os.path.isfile(tmp_out_png) and os.path.getsize(tmp_out_png) > 0:
                        rendered = True
                    else:
                        detail = (err_raw or out_raw).decode("utf-8", errors="replace").strip()
                        last_err = detail or err_kind or "magick failed"

        if rendered:
            os.replace(tmp_out_png, png_path)
            return True, ""
        return False, last_err
    finally:
        if os.path.lexists(tmp_out_png):
            try:
                os.unlink(tmp_out_png)
            except OSError:
                pass


def cmd_embed_svg(args):
    if len(args) < 1:
        return emit({"ok": False, "error": "missing_svg_path"}, 1)
    export_root = default_export_dir()
    try:
        src_path = ensure_contained_file(args[0], export_root, {".svg"})
        out_path = ensure_contained_file(args[1] if len(args) >= 2 else src_path, export_root, {".svg"})
        raw = read_file_bounded(src_path, MAX_SVG_INPUT_BYTES, error_code=ERR_EXPORT_TOO_LARGE).decode("utf-8")
        embedded = embed_file_hrefs(raw, allowed_assets_dir=default_assets_dir())
        write_text_atomic(out_path, embedded)
        return emit({"ok": True, "path": out_path})
    except (LimitExceededError, OSError, UnicodeDecodeError, ValueError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)


def cmd_export_png(args):
    remove_svg = False
    pos = list(args)
    if pos and pos[0] == "--remove-svg":
        remove_svg = True
        pos.pop(0)
    if len(pos) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    export_root = default_export_dir()
    scale = _parse_safe_scale(pos[2] if len(pos) >= 3 else 2.0)
    svg_path = None
    try:
        svg_path = ensure_contained_file(pos[0], export_root, {".svg"})
        png_path = ensure_contained_file(pos[1], export_root, {".png"})
        raw = read_file_bounded(svg_path, MAX_SVG_INPUT_BYTES, error_code=ERR_EXPORT_TOO_LARGE).decode("utf-8")
        embedded = embed_file_hrefs(raw, allowed_assets_dir=default_assets_dir())
        rendered, last_err = render_embedded_svg_to_png(embedded, png_path, scale)
        if rendered:
            return emit({"ok": True, "path": png_path})
        return emit({"ok": False, "error": last_err or "no_svg_renderer"}, 1)
    except (LimitExceededError, OSError, UnicodeDecodeError, ValueError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    finally:
        if remove_svg and svg_path:
            try:
                st = os.lstat(svg_path)
                if stat.S_ISREG(st.st_mode):
                    os.unlink(svg_path)
            except OSError:
                pass


def cmd_export_stdin():
    try:
        line = read_stdin_line_bounded(sys.stdin.buffer, MAX_EXPORT_JOB_BYTES, error_code=ERR_EXPORT_TOO_LARGE)
    except (LimitExceededError, OSError, UnicodeDecodeError) as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    if not line:
        return emit({"ok": False, "error": "empty_stdin"}, 1)
    try:
        job = json.loads(line)
    except json.JSONDecodeError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    if not isinstance(job, dict):
        return emit({"ok": False, "error": "invalid_job"}, 1)

    mode_val = job.get("mode")
    out_val = job.get("outPath")
    svg_val = job.get("svg")
    if not isinstance(mode_val, str) or not isinstance(out_val, str) or not isinstance(svg_val, str):
        return emit({"ok": False, "error": "invalid_job"}, 1)
    mode = mode_val.lower()
    if mode not in ("svg", "png") or not svg_val:
        return emit({"ok": False, "mode": mode, "error": "invalid_job"}, 1)
    if len(svg_val.encode("utf-8")) > MAX_SVG_INPUT_BYTES:
        return emit({"ok": False, "mode": mode, "error": ERR_EXPORT_TOO_LARGE}, 1)

    scale = _parse_safe_scale(job.get("scale", 2.0))
    required_ext = ".svg" if mode == "svg" else ".png"
    try:
        out_path = ensure_contained_file(out_val, default_export_dir(), {required_ext})
        embedded = embed_file_hrefs(svg_val, allowed_assets_dir=default_assets_dir())
        if mode == "svg":
            write_text_atomic(out_path, embedded)
            return emit({"ok": True, "mode": "svg", "path": out_path})
        rendered, last_err = render_embedded_svg_to_png(embedded, out_path, scale)
        if rendered:
            return emit({"ok": True, "mode": "png", "path": out_path})
        return emit({"ok": False, "mode": "png", "error": last_err or "no_svg_renderer"}, 1)
    except (LimitExceededError, OSError, ValueError) as exc:
        return emit({"ok": False, "mode": mode, "error": str(exc)}, 1)


def cmd_delete_board_file(args):
    if len(args) < 2:
        return emit({"ok": False, "error": "usage"}, 1)
    board_id = args[1]
    if not BOARD_ID_RE.fullmatch(board_id) or board_id in RESERVED_IDS:
        return emit({"ok": False, "error": "invalid_board_id"}, 1)
    try:
        boards_dir = ensure_contained_dir(args[0], default_boards_dir())
    except ValueError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    dfd = -1
    try:
        dir_flags = os.O_RDONLY | getattr(os, "O_DIRECTORY", 0) | getattr(os, "O_NOFOLLOW", 0)
        dfd = os.open(boards_dir, dir_flags)
        name = board_id + ".json"
        try:
            st = os.lstat(name, dir_fd=dfd)
        except FileNotFoundError:
            return emit({"ok": True})
        if not stat.S_ISREG(st.st_mode):
            return emit({"ok": False, "error": "not_a_regular_file"}, 1)
        os.unlink(name, dir_fd=dfd)
        return emit({"ok": True})
    except OSError as exc:
        return emit({"ok": False, "error": str(exc)}, 1)
    finally:
        if dfd >= 0:
            os.close(dfd)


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
