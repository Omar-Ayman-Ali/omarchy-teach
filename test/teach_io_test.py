#!/usr/bin/python3
"""Unit tests for teach_io.py bounded reads, clipboard caps, and export limits."""

import io
import importlib.util
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest

PLUGIN_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT_PATH = os.path.join(PLUGIN_DIR, "teach_io.py")

spec = importlib.util.spec_from_file_location("teach_io", SCRIPT_PATH)
teach_io = importlib.util.module_from_spec(spec)
spec.loader.exec_module(teach_io)


def make_tiny_png():
    # Minimal valid 1x1 PNG
    return (
        b"\x89PNG\r\n\x1a\n"
        b"\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89"
        b"\x00\x00\x00\nIDATx\x9cc`\x00\x00\x00\x02\x00\x01\xe5\x27\xde\xfc"
        b"\x00\x00\x00\x00IEND\xaeB`\x82"
    )


def run_helper(args, stdin_bytes=None, env=None):
    return subprocess.run(
        [sys.executable, SCRIPT_PATH, *args],
        input=stdin_bytes,
        capture_output=True,
        env=env,
        timeout=15,
    )


class TeachIoBoundsTests(unittest.TestCase):
    def test_read_file_bounded_accepts_exact_and_rejects_over(self):
        with tempfile.TemporaryDirectory() as tmp:
            p = os.path.join(tmp, "sample.bin")
            with open(p, "wb") as f:
                f.write(b"abcdef")
            self.assertEqual(teach_io.read_file_bounded(p, 6), b"abcdef")
            with self.assertRaises(teach_io.LimitExceededError):
                teach_io.read_file_bounded(p, 5)

    def test_read_file_bounded_rejects_fifo(self):
        with tempfile.TemporaryDirectory() as tmp:
            fifo = os.path.join(tmp, "pipe.png")
            os.mkfifo(fifo)
            with self.assertRaises(OSError):
                teach_io.read_file_bounded(fifo, 1024)

    def test_copy_and_import_image_enforces_size_and_batch_limits(self):
        with tempfile.TemporaryDirectory() as tmp:
            assets = os.path.join(tmp, "assets")
            ok_png = os.path.join(tmp, "ok.png")
            big_png = os.path.join(tmp, "big.png")
            with open(ok_png, "wb") as f:
                f.write(make_tiny_png())
            with open(big_png, "wb") as f:
                f.truncate(teach_io.MAX_IMAGE_BYTES + 1)

            res = run_helper(["import-image", assets, ok_png, big_png])
            self.assertEqual(res.returncode, 0)
            payload = json.loads(res.stdout.decode("utf-8"))
            self.assertTrue(payload["ok"])
            self.assertEqual(len(payload["images"]), 1)
            self.assertEqual(payload["skippedTooLarge"], 1)

            res_big_only = run_helper(["import-image", assets, big_png])
            self.assertEqual(res_big_only.returncode, 0)
            payload_big = json.loads(res_big_only.stdout.decode("utf-8"))
            self.assertFalse(payload_big["ok"])
            self.assertEqual(payload_big["reason"], "image_too_large")

            # Batch cap (MAX_IMPORT_BATCH + 2)
            batch_paths = []
            for i in range(teach_io.MAX_IMPORT_BATCH + 2):
                bp = os.path.join(tmp, f"b{i}.png")
                with open(bp, "wb") as f:
                    f.write(make_tiny_png())
                batch_paths.append(bp)
            res_batch = run_helper(["import-image", assets, *batch_paths])
            payload_batch = json.loads(res_batch.stdout.decode("utf-8"))
            self.assertTrue(payload_batch["ok"])
            self.assertEqual(len(payload_batch["images"]), teach_io.MAX_IMPORT_BATCH)
            self.assertEqual(payload_batch["skippedLimit"], 2)
            # Deduplication kept only 1 stored asset for identical PNG bytes
            self.assertEqual(len([n for n in os.listdir(assets) if n.startswith("img_")]), 1)

    def test_paste_image_bounds_streaming_wl_paste(self):
        with tempfile.TemporaryDirectory() as tmp:
            bin_dir = os.path.join(tmp, "bin")
            assets = os.path.join(tmp, "assets")
            os.makedirs(bin_dir)
            fake_wl = os.path.join(bin_dir, "wl-paste")
            with open(fake_wl, "w", encoding="utf-8") as f:
                f.write(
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
            os.chmod(fake_wl, os.stat(fake_wl).st_mode | stat.S_IXUSR)
            env = dict(os.environ)
            env["PATH"] = bin_dir + os.pathsep + env.get("PATH", "")

            res = run_helper(["paste-image", assets], env=env)
            self.assertEqual(res.returncode, 0)
            payload = json.loads(res.stdout.decode("utf-8"))
            self.assertFalse(payload["ok"])
            self.assertEqual(payload["reason"], "image_too_large")

            # Also verify oversized --list-types metadata is rejected
            with open(fake_wl, "w", encoding="utf-8") as f:
                f.write(
                    "#!/usr/bin/python3\n"
                    "import sys\n"
                    "sys.stdout.buffer.write(b'image/png\\n' * 10000)\n"
                )
            os.chmod(fake_wl, os.stat(fake_wl).st_mode | stat.S_IXUSR)
            res_meta = run_helper(["paste-image", assets], env=env)
            payload_meta = json.loads(res_meta.stdout.decode("utf-8"))
            self.assertFalse(payload_meta["ok"])
            self.assertEqual(payload_meta["reason"], "clipboard_too_large")

    def test_embed_file_hrefs_enforces_per_image_and_total_limits(self):
        with tempfile.TemporaryDirectory() as tmp:
            big_png = os.path.join(tmp, "huge.png")
            with open(big_png, "wb") as f:
                f.truncate(teach_io.MAX_IMAGE_BYTES + 1)
            svg = f'<svg><image href="file://{big_png}"/></svg>'
            with self.assertRaises(teach_io.LimitExceededError) as cm:
                teach_io.embed_file_hrefs(svg)
            self.assertEqual(str(cm.exception), "image_too_large")

            # Cumulative limit: 3 x 19 MiB base64 (~76 MiB) exceeds 64 MiB cap
            med_png = os.path.join(tmp, "med.png")
            with open(med_png, "wb") as f:
                f.truncate(19 * 1024 * 1024)
            multi_svg = (
                f'<svg>'
                f'<image href="file://{med_png}"/>'
                f'<image href="file://{med_png}"/>'
                f'<image href="file://{med_png}"/>'
                f'</svg>'
            )
            with self.assertRaises(teach_io.LimitExceededError) as cm2:
                teach_io.embed_file_hrefs(multi_svg)
            self.assertEqual(str(cm2.exception), "export_too_large")

            # Repeated refs exceeding MAX_EMBED_REFS fail cleanly
            png_small = os.path.join(tmp, "rep.png")
            with open(png_small, "wb") as f:
                f.write(make_tiny_png())
            many_refs = "<svg>" + (f'<image href="file://{png_small}"/>' * (teach_io.MAX_EMBED_REFS + 1)) + "</svg>"
            with self.assertRaises(teach_io.LimitExceededError) as cm3:
                teach_io.embed_file_hrefs(many_refs)
            self.assertEqual(str(cm3.exception), "export_too_large")

            # Non-local file:// host is left untouched
            remote_svg = '<svg><image href="file://example.com/tmp/a.png"/></svg>'
            self.assertEqual(teach_io.embed_file_hrefs(remote_svg), remote_svg)

    def test_export_stdin_and_export_png_enforce_limits_and_cleanup(self):
        with tempfile.TemporaryDirectory() as tmp:
            # Exact payload boundary with trailing LF succeeds; payload + 1 byte fails
            exact_line = b"a" * 32 + b"\n"
            self.assertEqual(teach_io.read_stdin_line_bounded(io.BytesIO(exact_line), 32), "a" * 32 + "\n")
            over_line = b"a" * 33 + b"\n"
            with self.assertRaises(teach_io.LimitExceededError):
                teach_io.read_stdin_line_bounded(io.BytesIO(over_line), 32)

            # Oversized stdin job line rejected without OOM
            oversized = b'{"mode":"svg","outPath":"/tmp/x.svg","svg":"' + (b"a" * (teach_io.MAX_EXPORT_JOB_BYTES + 10))
            res = run_helper(["export-stdin"], stdin_bytes=oversized)
            self.assertEqual(res.returncode, 1)
            payload = json.loads(res.stdout.decode("utf-8"))
            self.assertFalse(payload["ok"])
            self.assertEqual(payload["error"], "export_too_large")

            # Valid stdin SVG export embeds local image
            png_path = os.path.join(tmp, "ok.png")
            out_svg = os.path.join(tmp, "out.svg")
            with open(png_path, "wb") as f:
                f.write(make_tiny_png())
            job = json.dumps({
                "mode": "svg",
                "outPath": out_svg,
                "scale": 2,
                "svg": f'<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><image href="file://{png_path}"/></svg>',
            }).encode("utf-8") + b"\n"
            res_ok = run_helper(["export-stdin"], stdin_bytes=job)
            self.assertEqual(res_ok.returncode, 0)
            self.assertTrue(json.loads(res_ok.stdout.decode("utf-8"))["ok"])
            with open(out_svg, "r", encoding="utf-8") as f:
                self.assertIn("data:image/png;base64,", f.read())

            # export-png --remove-svg cleans up oversized staging SVG
            big_svg = os.path.join(tmp, "big.svg")
            out_png = os.path.join(tmp, "out.png")
            with open(big_svg, "wb") as f:
                f.truncate(teach_io.MAX_SVG_INPUT_BYTES + 1)
            res_png = run_helper(["export-png", "--remove-svg", big_svg, out_png])
            self.assertEqual(res_png.returncode, 1)
            self.assertEqual(json.loads(res_png.stdout.decode("utf-8"))["error"], "export_too_large")
            self.assertFalse(os.path.exists(big_svg))


if __name__ == "__main__":
    unittest.main()
