import functools
import http.server
import sys


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, must-revalidate")
        self.send_header("Expires", "0")
        super().end_headers()


port = int(sys.argv[1])
handler = functools.partial(NoCacheHandler, directory=sys.argv[2])
http.server.ThreadingHTTPServer(("127.0.0.1", port), handler).serve_forever()

