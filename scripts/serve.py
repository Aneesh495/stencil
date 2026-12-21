#!/usr/bin/env python3
"""
Simple HTTP server to preview the Stencil Studio Web Workbench locally.
"""

import errno
import http.server
import socketserver
import os
import sys

PORT = 8080
DIRECTORY = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "web")

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def log_message(self, format, *args):
        # Suppress noisy request logs
        pass

def run():
    port = PORT
    for attempt in range(10):
        try:
            with socketserver.TCPServer(("127.0.0.1", port), Handler) as httpd:
                print("==========================================================")
                print(f" Stencil Studio running at http://127.0.0.1:{port}", flush=True)
                print(" Press Ctrl+C to terminate the server.")
                print("==========================================================")
                httpd.serve_forever()
                return 0
        except OSError as e:
            if e.errno == errno.EADDRINUSE:
                port += 1
            else:
                raise
    print(f"Cannot start Stencil Studio: ports {PORT}-{port - 1} are in use.", file=sys.stderr)
    return 1

if __name__ == "__main__":
    try:
        sys.exit(run())
    except KeyboardInterrupt:
        print("\nServer stopped.")
        sys.exit(0)
