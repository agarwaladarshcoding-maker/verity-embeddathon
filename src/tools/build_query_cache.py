"""Embed evaluation and demo messages through the local proxy and merge them into
src/app/assets/data/query_cache.json (text -> 512-d vector). Only new texts are sent, so every
evaluation message costs one model call, once. Usage: build_query_cache.py [proxy_url]"""
import json, pathlib, sys, urllib.request, concurrent.futures as cf
SRC = pathlib.Path(__file__).resolve().parent.parent          # src/
REPO = SRC.parent
PROXY = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8787"
OUT = SRC / "app/assets/data/query_cache.json"
texts = []
for f in sorted((REPO / "evaluation/sets").glob("*.json")):
    texts += [r["text"] for r in json.loads(f.read_text())]
for f in sorted((REPO / "evaluation/finder").glob("*.json")):
    texts += [r["text"] for r in json.loads(f.read_text())]
texts += ["क्या यह योजना असली है?", "फॉरवर्ड किया संदेश जाँचें", "मेरे पैसे चले गए"]  # hero chips (hi)
texts = list(dict.fromkeys(t.strip() for t in texts))
out = json.loads(OUT.read_text()) if OUT.exists() else {}
todo = [t for t in texts if t not in out]
def one(t):
    req = urllib.request.Request(PROXY + "/embed", data=json.dumps({"text": t}).encode(), headers={"content-type": "application/json"})
    for attempt in range(4):
        try:
            return t, [round(x, 4) for x in json.load(urllib.request.urlopen(req, timeout=60))["embedding"]]
        except Exception:
            import time; time.sleep(2 * (attempt + 1))
    raise SystemExit(f"failed: {t[:40]}")
with cf.ThreadPoolExecutor(4) as ex:
    for t, v in ex.map(one, todo): out[t] = v
OUT.write_text(json.dumps(out, ensure_ascii=False))
print(f"{len(todo)} new, {len(out)} cached")
