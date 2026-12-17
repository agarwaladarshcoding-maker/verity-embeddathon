"""Embeds registry records that have no vector yet (scams, legit) with Param 2 and appends them to
data/vectors/{name}_2048.npy / _512.npy and ids.json. Same recipe as the original corpus: no instruction,
2048 dimensions, first 512 kept and re-normalised. Every call is logged (metadata only) to data/model_calls.jsonl.
Needs PARAM2_URL / PARAM2_API_KEY / PARAM2_MODEL in the environment or in the file named by VERITY_ENV_FILE. Stdlib only."""
import ast, json, math, os, pathlib, struct, time, urllib.request
SRC = pathlib.Path(__file__).resolve().parent.parent
VEC, REG, LOG = SRC / "data/vectors", SRC / "data/registry", SRC / "data/model_calls.jsonl"
f = os.environ.get("VERITY_ENV_FILE")
if f:
    for l in pathlib.Path(f).read_text().splitlines():
        if "=" in l and not l.lstrip().startswith("#"):
            k, v = l.split("=", 1); os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))
URL, KEY, MODEL = os.environ["PARAM2_URL"], os.environ["PARAM2_API_KEY"], os.environ["PARAM2_MODEL"]

def read_npy(p):
    b = p.read_bytes(); hl = struct.unpack("<H", b[8:10])[0]; h = ast.literal_eval(b[10:10 + hl].decode())
    n, d = h["shape"]; return n, d, list(struct.unpack(f"<{n*d}e", b[10 + hl:]))
def write_npy(p, n, d, vals):
    hdr = f"{{'descr': '<f2', 'fortran_order': False, 'shape': ({n}, {d}), }}"
    hdr += " " * ((64 - (10 + len(hdr) + 1) % 64) % 64) + "\n"
    p.write_bytes(b"\x93NUMPY\x01\x00" + struct.pack("<H", len(hdr)) + hdr.encode() + struct.pack(f"<{n*d}e", *vals))
def embed(texts):
    body = {"model": MODEL, "input": texts, "dimensions": 2048}
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), method="POST", headers={
        "Authorization": "Bearer " + KEY, "Content-Type": "application/json", "User-Agent": "verity-corpus/0.1"})
    return json.load(urllib.request.urlopen(req, timeout=120))

SETS = {"scams": ("scam_patterns.json", "exemplars"), "legit": ("legit_exemplars.json", "exemplars")}
ids = json.loads((VEC / "ids.json").read_text())
for name, (reg, key) in SETS.items():
    recs = json.loads((REG / reg).read_text())[key]
    new = [r for r in recs if r["id"] not in set(ids[name])]
    if not new: print(name, "up to date"); continue
    vecs = []
    for i in range(0, len(new), 48):
        chunk = new[i:i + 48]; r = embed([c["text"] for c in chunk]); vecs += [d["embedding"] for d in r["data"]]
        with LOG.open("a") as fh:
            fh.write(json.dumps({"t": time.strftime("%Y-%m-%dT%H:%M:%S"), "purpose": f"corpus:{name}", "endpoint": "/v1/embeddings",
                                 "n": len(chunk), "instruction": None, "dimensions": 2048, "tokens": r.get("usage", {}).get("prompt_tokens")}) + "\n")
    for dims, tag in ((2048, "2048"), (512, "512")):
        n, d, old = read_npy(VEC / f"{name}_{tag}.npy"); assert d == dims and n == len(ids[name])
        add = []
        for v in vecs:
            v = v[:dims]; nn = math.sqrt(sum(x * x for x in v)) or 1.0; add += [x / nn for x in v]
        write_npy(VEC / f"{name}_{tag}.npy", n + len(new), d, old + add)
    ids[name] += [r["id"] for r in new]
    print(name, "+", len(new))
(VEC / "ids.json").write_text(json.dumps(ids))
