"""Pack data/vectors/*_512.npy (float16) into app assets: float32 .bin + manifest.json. Stdlib only."""
import ast, json, pathlib, struct, shutil
ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC, REG = ROOT / "data/vectors", ROOT / "data/registry"
OUT = ROOT / "app/assets/vectors"; DATA = ROOT / "app/assets/data"
OUT.mkdir(parents=True, exist_ok=True); DATA.mkdir(parents=True, exist_ok=True)

def read_npy(p):
    b = p.read_bytes(); assert b[:6] == b"\x93NUMPY"
    hl = struct.unpack("<H", b[8:10])[0]; hdr = ast.literal_eval(b[10:10 + hl].decode())
    assert hdr["descr"] == "<f2" and not hdr["fortran_order"], hdr
    n, d = hdr["shape"]; raw = b[10 + hl:]
    return n, d, list(struct.unpack(f"<{n*d}e", raw))

ids = json.loads((SRC / "ids.json").read_text()); manifest = {}
for name, idl in ids.items():
    n, d, vals = read_npy(SRC / f"{name}_512.npy"); assert n == len(idl), (name, n, len(idl))
    (OUT / f"{name}.bin").write_bytes(struct.pack(f"<{n*d}f", *vals))
    manifest[name] = {"ids": idl, "dim": d}
(OUT / "manifest.json").write_text(json.dumps(manifest))
for f in ["schemes", "schemes_handadded", "scam_patterns", "legit_exemplars", "known_fakes", "channels", "news_reports"]:
    shutil.copy(REG / f"{f}.json", DATA / f"{f}.json")
print({k: len(v["ids"]) for k, v in manifest.items()})
