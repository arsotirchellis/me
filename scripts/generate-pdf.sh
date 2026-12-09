#!/usr/bin/env bash
# Regenerates the committed CV PDF from index.html using headless Chrome via CDP.
# Serves the repo over ephemeral localhost HTTP, waits for web fonts to load,
# prints to a temporary file, sanitizes PDF /Info metadata, validates fonts and
# structure, and atomically replaces Archontellis-Rafail-Sotirchellis-CV.pdf.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_ROOT/Archontellis-Rafail-Sotirchellis-CV.pdf"

PROFILE=""
TMP_OUT=""
CHROME_LOG=""

cleanup() {
    if [[ -n "$PROFILE" && -d "$PROFILE" ]]; then
        rm -rf "$PROFILE" 2>/dev/null || true
    fi
}
trap cleanup EXIT

find_chrome() {
    if [[ -n "${CHROME:-}" ]]; then
        if [[ -x "$CHROME" ]]; then
            printf '%s\n' "$CHROME"
            return 0
        fi
        echo "CHROME is set to '$CHROME' but is not executable" >&2
        return 1
    fi
    local candidates=(
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
        "/Applications/Chromium.app/Contents/MacOS/Chromium"
    )
    local bin
    for bin in "${candidates[@]}"; do
        if [[ -x "$bin" ]]; then
            printf '%s\n' "$bin"
            return 0
        fi
    done
    for bin in google-chrome google-chrome-stable chromium chromium-browser; do
        if command -v "$bin" >/dev/null 2>&1; then
            command -v "$bin"
            return 0
        fi
    done
    echo "Could not find Chrome/Chromium. Set CHROME=/path/to/chrome." >&2
    return 1
}

if ! command -v python3 >/dev/null 2>&1; then
    echo "python3 is required to run scripts/generate-pdf.sh" >&2
    exit 1
fi

CHROME_BIN="$(find_chrome)"
PROFILE="$(mktemp -d)"
TMP_OUT="$PROFILE/cv.pdf"
CHROME_LOG="$PROFILE/chrome.log"

python3 - "$REPO_ROOT" "$CHROME_BIN" "$PROFILE" "$TMP_OUT" "$CHROME_LOG" <<'PYEOF'
import base64
import functools
import hashlib
import http.server
import json
import os
import re
import signal
import socket
import struct
import subprocess
import sys
import threading
import time
import urllib.request

repo_root, chrome_bin, profile, tmp_out, chrome_log = sys.argv[1:6]


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


class CDPWebSocket:
    def __init__(self, host: str, port: int, path: str, timeout: float = 30.0):
        self.sock = socket.create_connection((host, port), timeout=timeout)
        self.sock.settimeout(timeout)
        key = base64.b64encode(os.urandom(16)).decode("ascii")
        req = (
            f"GET {path} HTTP/1.1\r\n"
            f"Host: {host}:{port}\r\n"
            f"Upgrade: websocket\r\n"
            f"Connection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {key}\r\n"
            f"Sec-WebSocket-Version: 13\r\n\r\n"
        )
        self.sock.sendall(req.encode("ascii"))
        resp = b""
        while b"\r\n\r\n" not in resp:
            chunk = self.sock.recv(4096)
            if not chunk:
                raise RuntimeError("WebSocket handshake closed prematurely")
            resp += chunk
        header, rest = resp.split(b"\r\n\r\n", 1)
        if b"101 " not in header.splitlines()[0]:
            raise RuntimeError(f"WebSocket handshake failed: {header.decode('latin1')}")
        self.buf = bytearray(rest)
        self.next_id = 1
        self.events = []

    def _read_exact(self, n: int) -> bytes:
        while len(self.buf) < n:
            chunk = self.sock.recv(65536)
            if not chunk:
                raise RuntimeError("WebSocket connection closed")
            self.buf.extend(chunk)
        data = bytes(self.buf[:n])
        del self.buf[:n]
        return data

    def send_text(self, text: str) -> None:
        payload = text.encode("utf-8")
        mask = os.urandom(4)
        length = len(payload)
        header = bytearray([0x81])
        if length < 126:
            header.append(0x80 | length)
        elif length < 65536:
            header.append(0x80 | 126)
            header.extend(struct.pack("!H", length))
        else:
            header.append(0x80 | 127)
            header.extend(struct.pack("!Q", length))
        header.extend(mask)
        masked = bytes(b ^ mask[i & 3] for i, b in enumerate(payload))
        self.sock.sendall(bytes(header) + masked)

    def recv_frame(self) -> tuple[int, bytes]:
        b1, b2 = self._read_exact(2)
        opcode = b1 & 0x0F
        masked = bool(b2 & 0x80)
        length = b2 & 0x7F
        if length == 126:
            length = struct.unpack("!H", self._read_exact(2))[0]
        elif length == 127:
            length = struct.unpack("!Q", self._read_exact(8))[0]
        mask = self._read_exact(4) if masked else None
        data = self._read_exact(length)
        if mask:
            data = bytes(b ^ mask[i & 3] for i, b in enumerate(data))
        return opcode, data

    def recv_json(self) -> dict:
        chunks = []
        while True:
            opcode, data = self.recv_frame()
            if opcode == 0x8:  # close
                raise RuntimeError("WebSocket closed by browser")
            if opcode == 0x9:  # ping -> pong
                self.sock.sendall(b"\x8a\x80" + os.urandom(4))
                continue
            if opcode == 0xA:  # pong
                continue
            chunks.append(data)
            # Small/single-frame CDP messages; handle fragmentation via JSON parse
            try:
                return json.loads(b"".join(chunks).decode("utf-8"))
            except json.JSONDecodeError:
                continue

    def call(self, method: str, params: dict | None = None) -> dict:
        msg_id = self.next_id
        self.next_id += 1
        payload = {"id": msg_id, "method": method}
        if params is not None:
            payload["params"] = params
        self.send_text(json.dumps(payload))
        while True:
            msg = self.recv_json()
            if msg.get("id") == msg_id:
                if "error" in msg:
                    raise RuntimeError(f"CDP {method} failed: {msg['error']}")
                return msg.get("result", {})
            self.events.append(msg)

    def wait_for_event(self, method: str, timeout: float = 20.0) -> dict:
        for i, ev in enumerate(self.events):
            if ev.get("method") == method:
                return self.events.pop(i)
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            msg = self.recv_json()
            if msg.get("method") == method:
                return msg
            self.events.append(msg)
        raise TimeoutError(f"Timed out waiting for CDP event {method}")

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass


def sanitize_pdf_info(pdf_bytes: bytes) -> bytes:
    """Replace HeadlessChrome /Creator and set /Author while keeping xref offsets exact."""
    xref_match = re.search(rb"startxref\s+(\d+)\s+%%EOF\s*$", pdf_bytes)
    if not xref_match:
        return pdf_bytes
    xref_pos = int(xref_match.group(1))
    trailer_part = pdf_bytes[xref_pos:]
    info_ref = re.search(rb"/Info\s+(\d+)\s+0\s+R", trailer_part)
    if not info_ref:
        return pdf_bytes
    info_obj_num = int(info_ref.group(1))
    obj_re = re.compile(
        rf"(?:^|\n)({info_obj_num}\s+0\s+obj\b.*?endobj)".encode("ascii"),
        re.S,
    )
    m = obj_re.search(pdf_bytes, 0, xref_pos)
    if not m:
        return pdf_bytes
    old_obj = m.group(1)
    obj_start = m.start(1)
    obj_end = m.end(1)

    # Preserve Title, CreationDate, ModDate; replace Creator and add Author.
    def extract_field(name: bytes) -> bytes | None:
        fm = re.search(rb"/" + name + rb"\s*(\((?:\\.|[^\\)])*\)|<[0-9A-Fa-f\s]*>)", old_obj)
        return fm.group(1) if fm else None

    fields = []
    title = extract_field(b"Title")
    if title:
        fields.append(b"/Title " + title)
    fields.append(b"/Author (Archontellis Rafail Sotirchellis)")
    fields.append(b"/Creator (Typeset CV Generator)")
    fields.append(b"/Producer (Skia/PDF)")
    cdate = extract_field(b"CreationDate")
    if cdate:
        fields.append(b"/CreationDate " + cdate)
    mdate = extract_field(b"ModDate")
    if mdate:
        fields.append(b"/ModDate " + mdate)

    new_obj = f"{info_obj_num} 0 obj\n<<\n  ".encode("ascii") + b"\n  ".join(fields) + b"\n>>\nendobj"
    delta = len(new_obj) - len(old_obj)
    updated_body = pdf_bytes[:obj_start] + new_obj + pdf_bytes[obj_end:xref_pos]

    # Rebuild classic xref table offsets shifted by delta for entries after obj_start.
    if not trailer_part.startswith(b"xref"):
        return pdf_bytes
    t_idx = trailer_part.index(b"trailer")
    xref_lines = trailer_part[:t_idx].splitlines(keepends=True)
    new_xref = bytearray()
    for line in xref_lines:
        em = re.match(rb"^(\d{10}) (\d{5}) ([nf])(\r?\n|\r|\s+\n)$", line)
        if em and em.group(3) == b"n":
            off = int(em.group(1))
            if off > obj_start:
                off += delta
            new_xref.extend(f"{off:010d} ".encode("ascii") + em.group(2) + b" n" + em.group(4))
        else:
            new_xref.extend(line)

    new_xref_pos = xref_pos + delta
    trailer_rest = re.sub(
        rb"startxref\s+\d+(\s+%%EOF\s*)$",
        f"startxref\n{new_xref_pos}".encode("ascii") + rb"\1",
        trailer_part[t_idx:],
    )
    return updated_body + bytes(new_xref) + trailer_rest


handler = functools.partial(QuietHandler, directory=repo_root)
httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
http_port = httpd.server_address[1]
http_thread = threading.Thread(target=httpd.serve_forever, daemon=True)
http_thread.start()

log_f = open(chrome_log, "wb")
proc = subprocess.Popen(
    [
        chrome_bin,
        "--headless=new",
        "--disable-gpu",
        "--no-first-run",
        "--no-default-browser-check",
        "--remote-debugging-port=0",
        f"--user-data-dir={profile}",
        "about:blank",
    ],
    stdout=log_f,
    stderr=log_f,
    start_new_session=True,
)

ws = None
try:
    port_file = os.path.join(profile, "DevToolsActivePort")
    deadline = time.monotonic() + 20.0
    debug_port = None
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            raise RuntimeError(f"Chrome exited early with code {proc.returncode}")
        if os.path.exists(port_file) and os.path.getsize(port_file) > 0:
            lines = open(port_file, encoding="utf-8").read().splitlines()
            if lines and lines[0].isdigit():
                debug_port = int(lines[0])
                break
        time.sleep(0.1)
    if debug_port is None:
        raise TimeoutError("Timed out waiting for Chrome DevToolsActivePort")

    # Find page target WebSocket
    page_ws_path = None
    while time.monotonic() < deadline:
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{debug_port}/json/list", timeout=2) as r:
                targets = json.loads(r.read().decode("utf-8"))
            for t in targets:
                if t.get("type") == "page" and t.get("webSocketDebuggerUrl"):
                    url = t["webSocketDebuggerUrl"]
                    page_ws_path = "/" + url.split("/", 3)[3]
                    break
            if page_ws_path:
                break
        except Exception:
            pass
        time.sleep(0.1)
    if not page_ws_path:
        raise RuntimeError("Could not discover Chrome page DevTools target")

    ws = CDPWebSocket("127.0.0.1", debug_port, page_ws_path, timeout=30.0)
    ws.call("Page.enable")
    ws.call("Runtime.enable")
    ws.call("Log.enable")
    # Request static TrueType weights from Google Fonts (modern Chrome UAs receive
    # variable WOFF2 fonts which Skia/PDF converts into bloated Type 3 outlines).
    ws.call("Emulation.setUserAgentOverride", {"userAgent": "Mozilla/5.0 (compatible)"})
    ws.call("Page.navigate", {"url": f"http://127.0.0.1:{http_port}/index.html"})
    ws.wait_for_event("Page.loadEventFired", timeout=20.0)

    # Wait for web fonts to finish loading (avoid fallback to system .SFNS Type 3 fonts)
    font_check = ws.call(
        "Runtime.evaluate",
        {
            "expression": (
                "(async () => {"
                "  await document.fonts.ready;"
                "  const loaded = [...document.fonts]"
                "    .filter(f => f.status === 'loaded')"
                "    .map(f => f.family.replace(/[\"']/g, ''));"
                "  return { loaded: [...new Set(loaded)] };"
                "})()"
            ),
            "awaitPromise": True,
            "returnByValue": True,
        },
    )
    loaded_fonts = font_check.get("result", {}).get("value", {}).get("loaded", [])
    required_fonts = {"Newsreader", "Source Sans 3"}
    missing = required_fonts - set(loaded_fonts)
    if missing:
        raise RuntimeError(f"Required web fonts failed to load: {sorted(missing)} (loaded: {loaded_fonts})")

    # Check for JS exceptions or CSP console errors
    errors = []
    for ev in ws.events:
        if ev.get("method") == "Runtime.exceptionThrown":
            errors.append(json.dumps(ev.get("params", {})))
        elif ev.get("method") == "Log.entryAdded":
            entry = ev.get("params", {}).get("entry", {})
            if entry.get("level") == "error":
                errors.append(entry.get("text", "console error"))
    if errors:
        raise RuntimeError("Browser errors while loading index.html:\n  " + "\n  ".join(errors))

    pdf_res = ws.call(
        "Page.printToPDF",
        {
            "printBackground": True,
            "displayHeaderFooter": False,
            "preferCSSPageSize": True,
            "generateTaggedPDF": True,
            "generateDocumentOutline": True,
        },
    )
    pdf_bytes = base64.b64decode(pdf_res["data"])
    pdf_bytes = sanitize_pdf_info(pdf_bytes)
    with open(tmp_out, "wb") as f:
        f.write(pdf_bytes)
finally:
    if ws is not None:
        ws.close()
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        proc.wait(timeout=5)
    log_f.close()
    httpd.shutdown()
    httpd.server_close()
PYEOF
status=$?
if [[ $status -ne 0 ]]; then
    if [[ -s "$CHROME_LOG" ]]; then
        echo "--- Chrome stderr ---" >&2
        tail -n 40 "$CHROME_LOG" >&2
    fi
    exit "$status"
fi

if [[ ! -s "$TMP_OUT" ]] || ! tail -c 64 "$TMP_OUT" | grep -q '%%EOF'; then
    echo "Generated PDF is empty or truncated" >&2
    exit 1
fi

if command -v pdffonts >/dev/null 2>&1; then
    FONTS_OUT="$(pdffonts "$TMP_OUT")"
    if ! printf '%s\n' "$FONTS_OUT" | grep -qi 'Newsreader'; then
        echo "Validation failed: Newsreader font not embedded in PDF" >&2
        printf '%s\n' "$FONTS_OUT" >&2
        exit 1
    fi
    if ! printf '%s\n' "$FONTS_OUT" | grep -qi 'SourceSans3\|Source Sans 3'; then
        echo "Validation failed: Source Sans 3 font not embedded in PDF" >&2
        printf '%s\n' "$FONTS_OUT" >&2
        exit 1
    fi
    if printf '%s\n' "$FONTS_OUT" | grep -q 'Type 3'; then
        echo "Validation failed: unexpected Type 3 fallback fonts found in PDF" >&2
        printf '%s\n' "$FONTS_OUT" >&2
        exit 1
    fi
fi

if command -v pdfinfo >/dev/null 2>&1; then
    pdfinfo "$TMP_OUT" >/dev/null
fi

mv "$TMP_OUT" "$OUT"
echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
