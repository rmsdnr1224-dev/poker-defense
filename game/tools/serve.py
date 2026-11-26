"""휴대폰 테스트용 웹 서버. 같은 와이파이의 휴대폰에서 접속한다.

데이터를 아끼려고 파일 내용 해시(ETag)로 304를 돌려준다.
index.wasm(39MB, gzip 12MB)은 빌드해도 내용이 안 바뀌므로 두 번째부터는 안 받는다.
새로 빌드하면 바뀐 파일(index.pck 등)만 받으므로 휴대폰에서 새로고침만 하면 된다.
실행: python tools/serve.py [포트]
"""
import hashlib
import http.server
import os
import socket
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build", "web")

_etags = {}  # 경로 -> ((크기, mtime), ETag). 빌드가 파일을 다시 써도 내용이 같으면 ETag 가 같다


def etag_of(path):
    st = os.stat(path)
    key = (st.st_size, st.st_mtime_ns)
    hit = _etags.get(path)
    if hit and hit[0] == key:
        return hit[1]
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    tag = '"%s"' % h.hexdigest()
    _etags[path] = (key, tag)
    return tag


class DevHandler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map,
                      ".wasm": "application/wasm", ".pck": "application/octet-stream"}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def send_head(self):
        self._etag = None
        path = self.translate_path(self.path)
        if os.path.isfile(path):
            self._etag = etag_of(path)
            # 터널(Cloudflare)이 gzip 하면서 ETag 를 약한 형태 W/"..." 로 바꿔 돌려준다
            sent = [t.strip().removeprefix("W/") for t in
                    (self.headers.get("If-None-Match") or "").split(",")]
            if self._etag in sent:
                self.send_response(304)  # 내용이 그대로 → 본문을 안 보낸다
                self.end_headers()
                return None
        return super().send_head()

    def end_headers(self):
        # no-cache = 저장은 하되 쓰기 전에 물어본다 (no-store 처럼 매번 다시 받지 않는다)
        self.send_header("Cache-Control", "no-cache")
        if getattr(self, "_etag", None):
            self.send_header("ETag", self._etag)
        super().end_headers()


def lan_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("8.8.8.8", 80))
        return s.getsockname()[0]
    finally:
        s.close()


if __name__ == "__main__":
    print(f"Serving {ROOT}")
    print(f"Phone URL: http://{lan_ip()}:{PORT}", flush=True)
    http.server.ThreadingHTTPServer(("0.0.0.0", PORT), DevHandler).serve_forever()
