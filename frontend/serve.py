"""
Tiny development web server for the frontend.

WHY THIS FILE EXISTS
    Python's built-in `python -m http.server` does not tell the browser
    "do not cache these files". During development that means Chrome can
    keep using an OLD copy of script.js or style.css after you edit them.

    This server is exactly the same, except it adds:

        Cache-Control: no-store

    so every reload always fetches the latest files. It is for local
    development only - the real website would be hosted elsewhere.

HOW TO RUN
    Open a terminal in the frontend folder and run:

        python serve.py

    Then open http://localhost:5500/index.html
"""

from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import sys


class NoCacheHandler(SimpleHTTPRequestHandler):
    """Serves the current folder and forbids browser caching."""

    def end_headers(self):
        self.send_header("Cache-Control", "no-store, max-age=0")
        self.send_header("Pragma", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):
        # Quieter log: only show the request line.
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


def main():
    port = 5500
    if len(sys.argv) > 1:
        port = int(sys.argv[1])

    # 0.0.0.0 = accept connections from this computer and from a phone on
    # the same Wi-Fi. The page is still only a local development server.
    server = ThreadingHTTPServer(("0.0.0.0", port), NoCacheHandler)
    print(f"Frontend running at http://localhost:{port}/index.html")
    print("On a phone on the same Wi-Fi, open http://<this-computer-ip>:5500/index.html")
    print("Press Ctrl+C to stop.")

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")
        server.server_close()


if __name__ == "__main__":
    main()
