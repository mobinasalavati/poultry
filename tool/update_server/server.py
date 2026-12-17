#!/usr/bin/env python3
"""Static HTTPS server for the Android update feed (latest.json + *.apk only)."""
import http.server
import re
import ssl

ROOT = "/var/www/poultry-updates"
CERT = "/etc/poultry-updates/update_server.crt"
KEY = "/etc/poultry-updates/server.key"
ALLOWED = re.compile(r"^/(latest\.json|[A-Za-z0-9._-]+\.apk)$")


class Handler(http.server.SimpleHTTPRequestHandler):
    server_version = "updates"
    sys_version = ""
    timeout = 20  # seconds; also bounds a stalled TLS handshake

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def _allowed(self):
        return bool(ALLOWED.match(self.path.split("?", 1)[0]))

    def do_GET(self):
        if not self._allowed():
            self.send_error(404)
            return
        super().do_GET()

    def do_HEAD(self):
        if not self._allowed():
            self.send_error(404)
            return
        super().do_HEAD()

    def end_headers(self):
        path = self.path.split("?", 1)[0]
        if path == "/latest.json":
            self.send_header("Cache-Control", "no-cache")
        elif path.endswith(".apk"):
            self.send_header("Cache-Control", "public, max-age=31536000, immutable")
        super().end_headers()

    def guess_type(self, path):
        if path.endswith(".apk"):
            return "application/vnd.android.package-archive"
        if path.endswith(".json"):
            return "application/json"
        return "application/octet-stream"


class TlsServer(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self, address, handler, context):
        super().__init__(address, handler)
        self._context = context

    def get_request(self):
        sock, addr = self.socket.accept()
        # The handshake happens lazily in the per-connection thread, so a
        # stalled client can never block the accept loop.
        return (
            self._context.wrap_socket(
                sock, server_side=True, do_handshake_on_connect=False
            ),
            addr,
        )


def main():
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    ctx.load_cert_chain(CERT, KEY)
    TlsServer(("0.0.0.0", 443), Handler, ctx).serve_forever()


if __name__ == "__main__":
    main()
