"""Embed grievance_exemplars.ALL through the proxy -> src/app/assets/data/grievance_vectors.json (text, 512-d). One model call each, once."""
import json, pathlib, sys, urllib.request, importlib.util
HERE = pathlib.Path(__file__).resolve().parent
PROXY = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8787"
spec = importlib.util.spec_from_file_location("g", HERE / "grievance_exemplars.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
out = []
for t in m.ALL:
    req = urllib.request.Request(PROXY + "/embed", data=json.dumps({"text": t}).encode(), headers={"content-type": "application/json"})
    v = json.load(urllib.request.urlopen(req, timeout=60))["embedding"]
    out.append({"id": f"g{len(out)}", "text": t, "v": [round(x, 4) for x in v[:512]]})
(HERE.parent / "app/assets/data/grievance_vectors.json").write_text(json.dumps(out, ensure_ascii=False))
print(len(out), "exemplars embedded")
