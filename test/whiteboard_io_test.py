#!/usr/bin/python3
"""Unit tests for whiteboard_io.py bounded reads, path containment, symlink safety, and export limits."""

import importlib.util
import io
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest

PLUGIN_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT_PATH = os.path.join(PLUGIN_DIR, "whiteboard_io.py")

spec = importlib.util.spec_from_file_location("whiteboard_io", SCRIPT_PATH)
whiteboard_io = importlib.util.module_from_spec(spec)
spec.loader.exec_module(whiteboard_io)


def make_tiny_png():
    return (
        b"\x89PNG\r\n\x1a\n"
        b"\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89"
        b"\x00\x00\x00\nIDATx\x9cc`\x00\x00\x00\x02\x00\x01\xe5\x27\xde\xfc"
        b"\x00\x00\x00\x00IEND\xaeB`\x82"
    )


def make_env(home_dir, extra_path=None):
    env = dict(os.environ)
    env["HOME"] = home_dir
    if extra_path:
        env["PATH"] = extra_path + os.pathsep + env.get("PATH", "")
    return env


def make_dirs(home_dir):
    state = os.path.join(home_dir, ".local", "state", "omarchy-teach")
    assets = os.path.join(state, "assets")
    boards = os.path.join(state, "boards")
    exports = os.path.join(home_dir, "Pictures", "omarchy-whiteboard")
    for d in (assets, boards, exports):
        os.makedirs(d, exist_ok=True)
    return assets, boards, exports


def run_helper(args, home_dir, stdin_bytes=None, extra_path=None):
    return subprocess.run(
        [sys.executable, SCRIPT_PATH, *args],
        input=stdin_bytes,
        capture_output=True,
        env=make_env(home_dir, extra_path=extra_path),
        timeout=15,
    )


class WhiteboardIoBoundsAndSecurityTests(unittest.TestCase):
    def test_read_file_bounded_accepts_exact_and_rejects_over_and_fifo(self):
        with tempfile.TemporaryDirectory() as tmp:
            p = os.path.join(tmp, "sample.bin")
            with open(p, "wb") as f:
                f.write(b"abcdef")
            self.assertEqual(whiteboard_io.read_file_bounded(p, 6), b"abcdef")
            with self.assertRaises(whiteboard_io.LimitExceededError):
                whiteboard_io.read_file_bounded(p, 5)

            fifo = os.path.join(tmp, "pipe.png")
            os.mkfifo(fifo)
            with self.assertRaises(OSError):
                whiteboard_io.read_file_bounded(fifo, 1024)

            link = os.path.join(tmp, "link.bin")
            os.symlink(p, link)
            with self.assertRaises(OSError):
                whiteboard_io.read_file_bounded(link, 1024, follow_symlinks=False)

    def test_parse_safe_scale_handles_nan_and_bounds(self):
        self.assertEqual(whiteboard_io._parse_safe_scale("nan"), 2.0)
        self.assertEqual(whiteboard_io._parse_safe_scale(float("inf")), 2.0)
        self.assertEqual(whiteboard_io._parse_safe_scale(0.1), 1.0)
        self.assertEqual(whiteboard_io._parse_safe_scale(99.0), 4.0)

    def test_svg_safety_rejects_dtd_external_refs_and_huge_dims(self):
        with self.assertRaises(ValueError):
            whiteboard_io.validate_svg_safe_for_render(b'<!DOCTYPE svg [<!ENTITY x "a">]><svg/>', 1.0)
        with self.assertRaises(ValueError):
            whiteboard_io.validate_svg_safe_for_render(b'<svg><image href="https://example.com/a.png"/></svg>', 1.0)
        with self.assertRaises(whiteboard_io.LimitExceededError):
            whiteboard_io.validate_svg_safe_for_render(b'<svg width="10000" height="10000"></svg>', 2.0)
        self.assertIsNone(whiteboard_io.parse_svg_root_dimensions(b'<!DOCTYPE svg><svg width="10" height="10"/>'))
        self.assertEqual(whiteboard_io.parse_svg_root_dimensions(b'<svg width="120" height="80"></svg>'), (120, 80))

    def test_copy_and_import_image_enforces_size_batch_symlink_and_containment(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets, _boards, _exports = make_dirs(tmp)
            ok_png = os.path.join(tmp, "ok.png")
            big_png = os.path.join(tmp, "big.png")
            link_png = os.path.join(tmp, "link.png")
            with open(ok_png, "wb") as f:
                f.write(make_tiny_png())
            with open(big_png, "wb") as f:
                f.truncate(whiteboard_io.MAX_IMAGE_BYTES + 1)
            os.symlink(ok_png, link_png)

            res = run_helper(["import-image", assets, ok_png, big_png, link_png], tmp)
            self.assertEqual(res.returncode, 0)
            payload = json.loads(res.stdout.decode("utf-8"))
            self.assertTrue(payload["ok"])
            self.assertEqual(len(payload["images"]), 1)
            self.assertEqual(payload["skippedTooLarge"], 1)

            # Reject uncontained assets_dir
            outside = os.path.join(tmp, "elsewhere")
            res_out = run_helper(["import-image", outside, ok_png], tmp)
            self.assertEqual(res_out.returncode, 1)
            self.assertEqual(json.loads(res_out.stdout.decode("utf-8"))["error"], "path_outside_allowed_dir")

            # Reject batch beyond MAX_IMPORT_BATCH and confirm dedup
            batch_paths = []
            for i in range(whiteboard_io.MAX_IMPORT_BATCH + 2):
                bp = os.path.join(tmp, f"b{i}.png")
                with open(bp, "wb") as f:
                    f.write(make_tiny_png())
                batch_paths.append(bp)
            res_batch = run_helper(["import-image", assets, *batch_paths], tmp)
            payload_batch = json.loads(res_batch.stdout.decode("utf-8"))
            self.assertTrue(payload_batch["ok"])
            self.assertEqual(len(payload_batch["images"]), whiteboard_io.MAX_IMPORT_BATCH)
            self.assertEqual(payload_batch["skippedLimit"], 2)
            self.assertEqual(len([n for n in os.listdir(assets) if n.startswith("img_")]), 1)

    def test_paste_image_bounds_streaming_wl_paste(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets, _boards, _exports = make_dirs(tmp)
            bin_dir = os.path.join(tmp, "bin")
            os.makedirs(bin_dir)
            fake_wl = os.path.join(bin_dir, "wl-paste")

            def write_wl(script_body):
                with open(fake_wl, "w", encoding="utf-8") as f:
                    f.write(script_body)
                os.chmod(fake_wl, os.stat(fake_wl).st_mode | stat.S_IXUSR)

            write_wl(
                "#!/usr/bin/python3\n"
                "import sys\n"
                "if '--list-types' in sys.argv:\n"
                "    sys.stdout.write('image/png\\n')\n"
                "else:\n"
                "    chunk = b'x' * 65536\n"
                "    while True:\n"
                "        try:\n"
                "            sys.stdout.buffer.write(chunk)\n"
                "            sys.stdout.buffer.flush()\n"
                "        except BrokenPipeError:\n"
                "            break\n"
            )
            res = run_helper(["paste-image", assets], tmp, extra_path=bin_dir)
            self.assertEqual(res.returncode, 0)
            self.assertEqual(json.loads(res.stdout.decode("utf-8"))["reason"], "image_too_large")

            write_wl(
                "#!/usr/bin/python3\n"
                "import sys\n"
                "sys.stdout.buffer.write(b'image/png\\n' * 10000)\n"
            )
            res_meta = run_helper(["paste-image", assets], tmp, extra_path=bin_dir)
            self.assertEqual(res_meta.returncode, 0)
            self.assertEqual(json.loads(res_meta.stdout.decode("utf-8"))["reason"], "clipboard_too_large")

    def test_embed_file_hrefs_containment_entity_unescape_and_limits(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets, _boards, _exports = make_dirs(tmp)
            # Single-quoted filename inside assets_dir embeds after html.unescape
            quoted_png = os.path.join(assets, "it's.png")
            with open(quoted_png, "wb") as f:
                f.write(make_tiny_png())
            svg_quoted = f'<svg><image href="file://{assets}/it&#39;s.png"/></svg>'
            self.assertIn("data:image/png;base64,", whiteboard_io.embed_file_hrefs(svg_quoted, allowed_assets_dir=assets))

            # File outside assets_dir is left unembedded
            outside_png = os.path.join(tmp, "secret.png")
            with open(outside_png, "wb") as f:
                f.write(make_tiny_png())
            outside_svg = f'<svg><image href="file://{outside_png}"/></svg>'
            self.assertEqual(whiteboard_io.embed_file_hrefs(outside_svg, allowed_assets_dir=assets), outside_svg)

            # Per-image limit
            big_png = os.path.join(assets, "huge.png")
            with open(big_png, "wb") as f:
                f.truncate(whiteboard_io.MAX_IMAGE_BYTES + 1)
            with self.assertRaises(whiteboard_io.LimitExceededError) as cm:
                whiteboard_io.embed_file_hrefs(f'<svg><image href="file://{big_png}"/></svg>', allowed_assets_dir=assets)
            self.assertEqual(str(cm.exception), "image_too_large")

            # Cumulative output limit
            med_png = os.path.join(assets, "med.png")
            with open(med_png, "wb") as f:
                f.truncate(19 * 1024 * 1024)
            multi_svg = f'<svg>' + f'<image href="file://{med_png}"/>' * 3 + '</svg>'
            # Cache deduplicates identical canonical path, so 3 distinct files hit the cumulative cap
            m2 = os.path.join(assets, "med2.png")
            m3 = os.path.join(assets, "med3.png")
            for p in (m2, m3):
                with open(p, "wb") as f:
                    f.truncate(19 * 1024 * 1024)
            distinct_multi = f'<svg><image href="file://{med_png}"/><image href="file://{m2}"/><image href="file://{m3}"/></svg>'
            with self.assertRaises(whiteboard_io.LimitExceededError) as cm2:
                whiteboard_io.embed_file_hrefs(distinct_multi, allowed_assets_dir=assets)
            self.assertEqual(str(cm2.exception), "export_too_large")

            # Ref count cap
            many_refs = "<svg>" + (f'<image href="file://{quoted_png}"/>' * (whiteboard_io.MAX_EMBED_REFS + 1)) + "</svg>"
            with self.assertRaises(whiteboard_io.LimitExceededError) as cm3:
                whiteboard_io.embed_file_hrefs(many_refs, allowed_assets_dir=assets)
            self.assertEqual(str(cm3.exception), "export_too_large")

            # Non-local host ignored
            remote_svg = '<svg><image href="file://example.com/tmp/a.png"/></svg>'
            self.assertEqual(whiteboard_io.embed_file_hrefs(remote_svg, allowed_assets_dir=assets), remote_svg)

    def test_export_stdin_export_png_and_delete_board_containment(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets, boards, exports = make_dirs(tmp)

            # Exact payload boundary with trailing LF succeeds; payload + 1 fails
            exact_line = b"a" * 32 + b"\n"
            self.assertEqual(whiteboard_io.read_stdin_line_bounded(io.BytesIO(exact_line), 32), "a" * 32 + "\n")
            with self.assertRaises(whiteboard_io.LimitExceededError):
                whiteboard_io.read_stdin_line_bounded(io.BytesIO(b"a" * 33 + b"\n"), 32)

            # Oversized stdin job line rejected
            oversized = b'{"mode":"svg","outPath":"/tmp/x.svg","svg":"' + (b"a" * (whiteboard_io.MAX_EXPORT_JOB_BYTES + 10))
            res = run_helper(["export-stdin"], tmp, stdin_bytes=oversized)
            self.assertEqual(res.returncode, 1)
            self.assertEqual(json.loads(res.stdout.decode("utf-8"))["error"], "export_too_large")

            # Non-string fields and uncontained outPath rejected
            res_bad_type = run_helper(["export-stdin"], tmp, stdin_bytes=b'{"mode":123,"outPath":"/x.svg","svg":"<svg/>"}\n')
            self.assertEqual(res_bad_type.returncode, 1)
            res_outside = run_helper(
                ["export-stdin"],
                tmp,
                stdin_bytes=(json.dumps({"mode": "svg", "outPath": os.path.join(tmp, "evil.svg"), "svg": "<svg/>"}) + "\n").encode("utf-8"),
            )
            self.assertEqual(res_outside.returncode, 1)
            self.assertEqual(json.loads(res_outside.stdout.decode("utf-8"))["error"], "path_outside_allowed_dir")

            # Valid stdin SVG export embeds contained asset
            png_path = os.path.join(assets, "ok.png")
            out_svg = os.path.join(exports, "out.svg")
            with open(png_path, "wb") as f:
                f.write(make_tiny_png())
            job = json.dumps({
                "mode": "svg",
                "outPath": out_svg,
                "scale": 2,
                "svg": f'<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><image href="file://{png_path}"/></svg>',
            }).encode("utf-8") + b"\n"
            res_ok = run_helper(["export-stdin"], tmp, stdin_bytes=job)
            self.assertEqual(res_ok.returncode, 0)
            self.assertTrue(json.loads(res_ok.stdout.decode("utf-8"))["ok"])
            with open(out_svg, "r", encoding="utf-8") as f:
                self.assertIn("data:image/png;base64,", f.read())

            # export-png --remove-svg cleans up oversized staging SVG inside exportDir
            big_svg = os.path.join(exports, "big.svg")
            out_png = os.path.join(exports, "out.png")
            with open(big_svg, "wb") as f:
                f.truncate(whiteboard_io.MAX_SVG_INPUT_BYTES + 1)
            res_png = run_helper(["export-png", "--remove-svg", big_svg, out_png], tmp)
            self.assertEqual(res_png.returncode, 1)
            self.assertEqual(json.loads(res_png.stdout.decode("utf-8"))["error"], "export_too_large")
            self.assertFalse(os.path.exists(big_svg))

            # delete-board-file rejects reserved id, symlink, and uncontained dir
            res_res = run_helper(["delete-board-file", boards, "constructor"], tmp)
            self.assertEqual(res_res.returncode, 1)
            victim = os.path.join(tmp, "victim.json")
            with open(victim, "w", encoding="utf-8") as f:
                f.write("{}")
            sym_board = os.path.join(boards, "sym.json")
            os.symlink(victim, sym_board)
            res_sym = run_helper(["delete-board-file", boards, "sym"], tmp)
            self.assertEqual(res_sym.returncode, 1)
            self.assertTrue(os.path.exists(victim))
            self.assertTrue(os.path.lexists(sym_board))

            # Normal regular board deletion works
            real_board = os.path.join(boards, "old-board.json")
            with open(real_board, "w", encoding="utf-8") as f:
                f.write("{}")
            res_del = run_helper(["delete-board-file", boards, "old-board"], tmp)
            self.assertEqual(res_del.returncode, 0)
            self.assertFalse(os.path.exists(real_board))


if __name__ == "__main__":
    unittest.main()
