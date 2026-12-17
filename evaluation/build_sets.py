"""Turns evaluation/sets/set_*.py (hand-written tuples) into evaluation/sets/*.json. Stdlib only."""
import importlib.util, json, pathlib
D = pathlib.Path(__file__).resolve().parent / "sets"
for py, var, out in [("set_a.py", "A", "heldout_a.json"), ("set_b.py", "B", "heldout_b.json"), ("set_c.py", "C", "heldout_c.json"), ("set_d.py", "D", "heldout_d.json"), ("set_e.py", "E", "heldout_e.json"), ("set_f.py", "F", "heldout_f.json"), ("set_g.py", "G", "heldout_g.json"), ("set_h.py", "H", "heldout_h.json")]:
    f = D / py
    if not f.exists():
        continue
    spec = importlib.util.spec_from_file_location("s", f); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    rows = [{"label": l, "group": g, "lang": lg, "text": t.strip(), "scheme": (None if s == "c" else s)} for l, g, lg, t, s in getattr(m, var)]
    (D / out).write_text(json.dumps(rows, ensure_ascii=False, indent=1))
    print(out, len(rows))
