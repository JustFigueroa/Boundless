"""Serve the included compiled app locally and open the default browser."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import webbrowser

preview = Path(__file__).resolve().parent.parent / "preview"
if not (preview / "index.html").exists():
    raise SystemExit("The compiled preview is missing.")
handler = partial(SimpleHTTPRequestHandler, directory=str(preview))
with ThreadingHTTPServer(("127.0.0.1", 8770), handler) as server:
    print("Boundless Connect: http://127.0.0.1:8770", flush=True)
    print("Keep this window open. Press Control-C to stop.", flush=True)
    webbrowser.open("http://127.0.0.1:8770")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
