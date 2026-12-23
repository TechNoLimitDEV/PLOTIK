"""A loopback-only publisher for updater tests. Payload consists of random data."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from zipfile import ZipFile, ZIP_STORED
from io import BytesIO
from hashlib import sha256
import json, os, re
raw = os.urandom(5_000_000)
buf = BytesIO()
with ZipFile(buf, "w", ZIP_STORED) as z:
    z.writestr("PLOTIK.test", raw)
archive = buf.getvalue()
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/manifest.json':
            body = json.dumps({"platforms":{"macOS-Intel":{
                "name":"PLOTIK-Game-macOS-Intel.zip","size":len(archive),
                "version":"0.1.0-alpha.1","sha256":sha256(archive).hexdigest(),
                "exe":"PLOTIK.test","files":{"PLOTIK.test":sha256(raw).hexdigest()}}}}).encode()
            self.send_response(200)
        elif self.path == '/PLOTIK-Game-macOS-Intel.zip':
            m=re.fullmatch(r'bytes=(\d+)-(\d+)',self.headers.get('Range',''))
            if not m:
                self.send_error(400)
                return
            a,b=map(int,m.groups())
            if a>0: __import__('time').sleep(.22)
            body=archive[a:b+1]
            self.send_response(206)
            self.send_header('Content-Range',f'bytes {a}-{b}/{len(archive)}')
        else:
            self.send_error(404)
            return
        self.send_header('Content-Length',str(len(body)))
        self.end_headers()
        try: self.wfile.write(body)
        except (BrokenPipeError,ConnectionResetError): pass
HTTPServer(('127.0.0.1',31842),Handler).serve_forever()
