"""Verity embedding proxy as a Vercel serverless function (stdlib only).

Same job as src/server/proxy.py: the app POSTs {"text": ...}; we add the fixed retrieval
instruction, call Param 2 Embedding, and return a 512-d unit vector. The key lives only in the
host's environment variables (PARAM2_URL, PARAM2_API_KEY, PARAM2_MODEL), never in the app or the repo.
Message text is never logged: one metadata line per model call goes to stdout.
"""
import hashlib, json, math, os, time, urllib.request
from collections import defaultdict, deque
from http.server import BaseHTTPRequestHandler

INSTRUCTION = "Represent this message for finding the matching government scheme, fraud pattern or help channel."
FETCH_DIMS, OUT_DIMS, MAX_CHARS = 2048, 512, 2000
RATE = int(os.environ.get("RATE_PER_MIN", "40"))
URL, KEY, MODEL = (os.environ.get(k, "") for k in ("PARAM2_URL", "PARAM2_API_KEY", "PARAM2_MODEL"))
_hits = defaultdict(deque)
_cache = {}

def _unit(v):
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / n for x in v]

def _embed(text):
    key = hashlib.sha256(f"{MODEL}|{FETCH_DIMS}|{INSTRUCTION}|{text}".encode()).hexdigest()
    if key in _cache:
        return _cache[key]
    body = {"model": MODEL, "input": [text], "dimensions": FETCH_DIMS, "instruction": INSTRUCTION}
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), method="POST", headers={
        "Authorization": "Bearer " + KEY, "Content-Type": "application/json", "User-Agent": "verity-proxy/0.1"})
    r = json.load(urllib.request.urlopen(req, timeout=25))
    vec = _unit(r["data"][0]["embedding"][:OUT_DIMS])
    if len(_cache) < 500:
        _cache[key] = vec
    print(json.dumps({"t": time.strftime("%Y-%m-%dT%H:%M:%S"), "purpose": "query", "endpoint": "/v1/embeddings",
                      "n": 1, "dimensions": FETCH_DIMS, "tokens": r.get("usage", {}).get("prompt_tokens")}), flush=True)
    return vec

class handler(BaseHTTPRequestHandler):
    def _send(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code)
        for k, v in (("Content-Type", "application/json"), ("Access-Control-Allow-Origin", "*"),
                     ("Access-Control-Allow-Headers", "content-type"), ("Content-Length", str(len(b)))):
            self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)

    def do_OPTIONS(self): self._send(204, {})

    def do_GET(self): self._send(200, {"ok": True, "model_configured": bool(URL and KEY and MODEL)})

    def do_POST(self):
        ip = (self.headers.get("x-forwarded-for") or self.client_address[0]).split(",")[0].strip()
        now = time.time(); q = _hits[ip]
        while q and now - q[0] > 60: q.popleft()
        if len(q) >= RATE: return self._send(429, {"error": "rate limited"})
        q.append(now)
        try:
            n = int(self.headers.get("Content-Length", "0"))
            text = json.loads(self.rfile.read(n))["text"].strip()
            if not text or len(text) > MAX_CHARS: return self._send(400, {"error": "text must be 1-2000 chars"})
            if not (URL and KEY and MODEL): return self._send(503, {"error": "model not configured"})
            vec = _embed(text)
            self._send(200, {"embedding": vec, "dim": len(vec), "cached": False})
        except (ValueError, KeyError, TypeError, AttributeError):
            self._send(400, {"error": "body must be JSON like {\"text\": \"...\"}"})
        except Exception as e:
            self._send(502, {"error": type(e).__name__})
