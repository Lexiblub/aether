#!/usr/bin/env python3
"""Shares one file, or takes files, over the local network. Prints the address first.

    share.py send <file>        the phone loads this file
    share.py get <folder>       the phone sends files into this folder

Only those who know the address can use it: it has a random part. The connection is not
encrypted, so others in the same network could listen. It ends after 15 quiet minutes.
"""
import hmac
import http.server
import mimetypes
import os
import random
import secrets
import shutil
import socket
import sys
import threading
import time
import urllib.parse

QUIET = 15 * 60
how, place = sys.argv[1], os.path.abspath(sys.argv[2])
token = secrets.token_urlsafe(12)
last = time.monotonic()

PAGE = """<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">
<title>Send to the laptop</title>
<style>body{font:18px system-ui;margin:0;padding:24px;background:#1e1e2e;color:#cdd6f4;max-width:30em}
label{display:block;padding:28px;border-radius:20px;background:#cba6f7;color:#11111b;text-align:center;font-weight:600}
input{display:none}li{margin:10px 0;overflow-wrap:anywhere}</style>
<h2>Send to the laptop</h2><label>Choose files<input type=file multiple></label><ul></ul>
<script>
const list = document.querySelector("ul");
document.querySelector("input").onchange = async event => {
    for (const file of event.target.files) {
        const row = list.appendChild(document.createElement("li"));
        await new Promise(done => {
            const r = new XMLHttpRequest();
            r.upload.onprogress = e => row.textContent = `${file.name}: ${Math.round(e.loaded / Math.max(1, e.total) * 100)} %`;
            r.onloadend = () => { row.textContent = `${file.name}: ${r.status === 201 ? "done" : "did not work"}`; done(); };
            r.open("PUT", location.pathname.replace(/\\/?$/, "/") + encodeURIComponent(file.name));
            r.send(file);
        });
    }
    event.target.value = "";
};
</script>"""


def say(*words):
    print("\t".join(words), flush=True)


def free_name(folder, name):
    """A name for a new file. Never a path, never a hidden file, never one that is there."""
    name = os.path.basename(name.replace("\\", "/")).lstrip(".").replace("\0", "")
    name = "".join(c for c in name if c.isprintable()).strip() or "file"
    stem, end = os.path.splitext(name)
    stem, end = stem[:80], end[:20]
    name, n = stem + end, 1
    while os.path.lexists(os.path.join(folder, name)):
        n += 1
        name = f"{stem} ({n}){end}"
    return os.path.join(folder, name)


class Handler(http.server.BaseHTTPRequestHandler):
    timeout = 60

    def log_message(self, *args):
        pass

    def rest(self):
        """What comes after the random part of the address, or None for strangers."""
        global last
        parts = urllib.parse.urlsplit(self.path).path.split("/", 2)
        if len(parts) < 2 or not hmac.compare_digest(parts[1].encode(), token.encode()):
            self.send_error(404)
            return None
        last = time.monotonic()
        return urllib.parse.unquote(parts[2]) if len(parts) > 2 else ""

    def do_HEAD(self):
        self.do_GET()

    def do_GET(self):
        if self.rest() is None:
            return
        if how == "get":
            page = PAGE.encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(page)))
            self.end_headers()
            if self.command == "GET":
                self.wfile.write(page)
            return
        try:
            file = open(place, "rb")
        except OSError:
            return self.send_error(404)
        with file:
            name = os.path.basename(place)
            self.send_response(200)
            self.send_header("Content-Type", mimetypes.guess_type(name)[0] or "application/octet-stream")
            self.send_header("Content-Length", str(os.fstat(file.fileno()).st_size))
            self.send_header("Content-Disposition", "attachment; filename*=UTF-8''" + urllib.parse.quote(name))
            self.send_header("X-Content-Type-Options", "nosniff")
            self.end_headers()
            if self.command == "GET":
                global last
                while part := file.read(1 << 18):
                    self.wfile.write(part)
                    last = time.monotonic()
                say("sent", name)

    def do_PUT(self):
        name = self.rest()
        if name is None:
            return
        size = int(self.headers.get("Content-Length") or -1)
        if how != "get" or not name or size < 0:
            return self.send_error(400)
        if size > shutil.disk_usage(place).free - (1 << 28):
            return self.send_error(507)
        global last
        temporary = os.path.join(place, f".aether-{secrets.token_hex(6)}.part")
        try:
            with os.fdopen(os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as file:
                left = size
                while left:
                    part = self.rfile.read(min(left, 1 << 18))
                    if not part:
                        raise ConnectionError
                    file.write(part)
                    left -= len(part)
                    last = time.monotonic()
            path = free_name(place, name)
            os.rename(temporary, path)
        except OSError as problem:
            if os.path.exists(temporary):
                os.unlink(temporary)
            if not isinstance(problem, (ConnectionError, TimeoutError)):
                self.send_error(500)
            return
        self.send_response(201)
        self.send_header("Content-Length", "0")
        self.end_headers()
        say("got", path)


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, request, client_address):
        pass                    # the phone went away


def own_address():
    """The address in the local network. Nothing is sent for this."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.connect(("192.0.2.1", 9))
        return s.getsockname()[0]


try:
    host = os.environ.get("AETHER_SHARE_HOST") or own_address()
except OSError:
    say("problem", "There is no network")
    sys.exit(1)
# Ten places that a firewall can let through (see scripts/firewall.sh), or else any free one
for port in random.sample(range(47110, 47120), 10) + [0]:
    try:
        server = Server((host, port), Handler)
        break
    except OSError:
        if port == 0:
            raise
name = "/" + urllib.parse.quote(os.path.basename(place)) if how == "send" else ""
say("address", f"http://{host}:{server.server_port}/{token}{name}")


def watch():
    while time.monotonic() - last < QUIET:
        time.sleep(5)
    server.shutdown()


threading.Thread(target=watch, daemon=True).start()
server.serve_forever()
