"""Verity embedding proxy. Stdlib only.

The app never sees the Param 2 key. It POSTs text here; we add the fixed retrieval
instruction, call Param 2, cache the vector, log the call (metadata only, never the text)
and return a 512-d unit vector.

Env (or a file named by VERITY_ENV_FILE with KEY=VALUE lines):
  PARAM2_URL, PARAM2_API_KEY, PARAM2_MODEL     required
  PORT (8787), VERITY_LOG, VERITY_CACHE_DIR, RATE_PER_MIN (30)
"""
import hashlib, json, math, os, pathlib, threading, time, urllib.request
from collections import defaultdict, deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = pathlib.Path(__file__).resolve().parent.parent
INSTRUCTION = "Represent this message for finding the matching government scheme, fraud pattern or help channel."
FETCH_DIMS, OUT_DIMS = 2048, 512          # corpus was built at 2048 and truncated to 512
MAX_CHARS = 2000

def load_env():
    f = os.environ.get("VERITY_ENV_FILE")
    if f:
        for l in pathlib.Path(f).read_text().splitlines():
            if "=" in l and not l.lstrip().startswith("#"):
                k, v = l.split("=", 1); os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))
load_env()
URL, KEY, MODEL = (os.environ.get(k, "") for k in ("PARAM2_URL", "PARAM2_API_KEY", "PARAM2_MODEL"))
LOG = pathlib.Path(os.environ.get("VERITY_LOG", ROOT / "data/model_calls.jsonl"))
CACHE = pathlib.Path(os.environ.get("VERITY_CACHE_DIR", ROOT / "server/cache")); CACHE.mkdir(parents=True, exist_ok=True)
RATE = int(os.environ.get("RATE_PER_MIN", "30"))
_lock = threading.Lock(); _hits = defaultdict(deque)

def unit(v):
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / n for x in v]

def embed(text: str):
    key = hashlib.sha256(f"{MODEL}|{FETCH_DIMS}|{INSTRUCTION}|{text}".encode()).hexdigest()
    f = CACHE / f"{key}.json"
    if f.exists():
        return json.loads(f.read_text()), True
    body = {"model": MODEL, "input": [text], "dimensions": FETCH_DIMS, "instruction": INSTRUCTION}
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), method="POST", headers={
        "Authorization": "Bearer " + KEY, "Content-Type": "application/json", "User-Agent": "verity-proxy/0.1"})
    r = json.load(urllib.request.urlopen(req, timeout=30))
    vec = unit(r["data"][0]["embedding"][:OUT_DIMS])
    f.write_text(json.dumps(vec))
    with _lock, LOG.open("a") as fh:
        fh.write(json.dumps({"t": time.strftime("%Y-%m-%dT%H:%M:%S"), "purpose": "query", "endpoint": "/v1/embeddings",
                             "n": 1, "instruction": INSTRUCTION, "dimensions": FETCH_DIMS,
                             "tokens": r.get("usage", {}).get("prompt_tokens")}) + "\n")
    return vec, False

class H(BaseHTTPRequestHandler):
    def _send(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code)
        for k, v in (("Content-Type", "application/json"), ("Access-Control-Allow-Origin", "*"),
                     ("Access-Control-Allow-Headers", "content-type"), ("Content-Length", str(len(b)))):
            self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)
    def do_OPTIONS(self): self._send(204, {})
    def do_GET(self):
        if self.path == "/health": self._send(200, {"ok": True, "model_configured": bool(URL and KEY and MODEL)})
        else: self._send(404, {"error": "not found"})
    def do_POST(self):
        if self.path != "/embed": return self._send(404, {"error": "not found"})
        ip = self.client_address[0]; now = time.time(); q = _hits[ip]
        while q and now - q[0] > 60: q.popleft()
        if len(q) >= RATE: return self._send(429, {"error": "rate limited"})
        q.append(now)
        try:
            n = int(self.headers.get("Content-Length", "0")); text = json.loads(self.rfile.read(n))["text"].strip()
            if not text or len(text) > MAX_CHARS: return self._send(400, {"error": "text must be 1-2000 chars"})
            if not (URL and KEY and MODEL): return self._send(503, {"error": "model not configured"})
            vec, cached = embed(text)
            self._send(200, {"embedding": vec, "dim": len(vec), "cached": cached})
        except (ValueError, KeyError, TypeError, AttributeError):
            self._send(400, {"error": "body must be JSON like {\"text\": \"...\"}"})
        except Exception as e:
            self._send(502, {"error": type(e).__name__})
    def log_message(self, *a): pass  # no request logging: messages are private

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8787"))
    print(f"verity proxy on :{port}  model_configured={bool(URL and KEY and MODEL)}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", port), H).serve_forever()
