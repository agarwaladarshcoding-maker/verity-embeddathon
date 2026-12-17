"""Builds src/app/assets/data/india_states.json: simplified state outlines for the map screen.

Source: DataMeet community maps, states.geojson (github.com/datameet/maps), CC BY 2.5 India.
Pass the downloaded geojson path as argv[1]. Rings are simplified (Douglas-Peucker) so the app asset stays small.
"""
import json, math, sys

TOL = 0.035  # degrees, about 4 km
RENAME = {"NCT of Delhi": "Delhi", "Arunanchal Pradesh": "Arunachal Pradesh",
          "Andaman & Nicobar Island": "Andaman & Nicobar Islands",
          "Dadara & Nagar Havelli": "Dadra & Nagar Haveli"}

def dp(pts, tol):
    if len(pts) < 3: return pts
    (x1, y1), (x2, y2) = pts[0], pts[-1]
    dx, dy = x2 - x1, y2 - y1; L = math.hypot(dx, dy) or 1e-12
    idx, dmax = 0, 0.0
    for i in range(1, len(pts) - 1):
        d = abs(dy * pts[i][0] - dx * pts[i][1] + x2 * y1 - y2 * x1) / L
        if d > dmax: idx, dmax = i, d
    if dmax <= tol: return [pts[0], pts[-1]]
    return dp(pts[:idx + 1], tol)[:-1] + dp(pts[idx:], tol)

def rings(g):
    polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    for poly in polys:
        yield poly[0]  # outer ring only

d = json.load(open(sys.argv[1]))
out = {}
for f in d["features"]:
    name = RENAME.get(f["properties"]["ST_NM"], f["properties"]["ST_NM"])
    rs = []
    for r in rings(f["geometry"]):
        pts = [(p[0], p[1]) for p in r]
        far = max(range(len(pts)), key=lambda i: (pts[i][0] - pts[0][0]) ** 2 + (pts[i][1] - pts[0][1]) ** 2)
        s = dp(pts[:far + 1], TOL)[:-1] + dp(pts[far:], TOL)  # closed ring: split at the farthest point
        if len(s) >= 4 and (len(r) > 40 or name in ("Chandigarh", "Delhi", "Puducherry", "Goa")):
            rs.append([[round(x, 2), round(y, 2)] for x, y in s])
    out.setdefault(name, []).extend(rs)
json.dump(out, open("src/app/assets/data/india_states.json", "w"), separators=(",", ":"))
print(len(out), "states", sum(len(v) for v in out.values()), "rings", sum(len(r) for v in out.values() for r in v), "points")
