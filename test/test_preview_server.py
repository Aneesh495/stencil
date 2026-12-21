"""Check the preview CLI on a disposable range of loopback ports."""
from contextlib import ExitStack, contextmanager
from pathlib import Path
import socket
import selectors
import runpy
from unittest.mock import MagicMock, patch
import subprocess
import sys
import unittest
from urllib.request import urlopen


SERVER = Path(__file__).resolve().parents[1] / "scripts/serve.py"


@contextmanager
def occupied_range(count):
    for _ in range(30):
        with ExitStack() as stack:
            first = stack.enter_context(socket.socket())
            first.bind(("127.0.0.1", 0))
            start = first.getsockname()[1]
            if start + count > 65535:
                continue
            first.listen()
            try:
                for port in range(start + 1, start + count):
                    sock = stack.enter_context(socket.socket())
                    sock.bind(("127.0.0.1", port))
                    sock.listen()
            except OSError:
                continue
            yield start
            return
    raise RuntimeError("Could not reserve a contiguous loopback port range")


class PreviewServerTest(unittest.TestCase):
    def test_local_preview_requests_a_loopback_listener(self):
        create = MagicMock()
        run = runpy.run_path(str(SERVER))["run"]
        with patch("socketserver.TCPServer", create):
            run()
        self.assertEqual(create.call_args.args[0], ("127.0.0.1", 8080))

    def test_piped_startup_reports_the_bound_port_before_shutdown(self):
        with occupied_range(1) as start:
            command = [
                sys.executable, "-E", "-c",
                "import runpy,sys; run=runpy.run_path(sys.argv[1])['run']; "
                "run.__globals__['PORT']=int(sys.argv[2]); sys.exit(run())",
                str(SERVER), str(start),
            ]
            with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE) as proc:
                try:
                    with selectors.DefaultSelector() as readable:
                        readable.register(proc.stdout, selectors.EVENT_READ)
                        self.assertTrue(readable.select(2), "startup did not flush its listening URL")
                    self.assertIn(b"Stencil Studio", proc.stdout.readline() + proc.stdout.readline())
                    url = f"http://127.0.0.1:{start + 1}/"
                    with urlopen(url, timeout=2) as response:
                        self.assertEqual(response.status, 200)
                finally:
                    proc.terminate()
                    proc.communicate(timeout=5)

    def test_all_candidate_ports_busy_is_reported_as_failure(self):
        with occupied_range(10) as start:
            result = subprocess.run(
                [sys.executable, "-c",
                 "import runpy, sys; run = runpy.run_path(sys.argv[1])['run']; "
                 "run.__globals__['PORT'] = int(sys.argv[2]); sys.exit(run())",
                 str(SERVER), str(start)],
                capture_output=True, text=True, timeout=10,
            )
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn(f"{start}-{start + 9}", result.stderr)
        self.assertNotIn("running at", result.stdout)


if __name__ == "__main__":
    unittest.main()
