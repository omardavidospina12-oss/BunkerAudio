"""Genera assets/world/countries.txt para el globo de radios.

Fuente: Natural Earth 1:110m Admin 0 Countries (dominio público), https://www.naturalearthdata.com
  python tool/make_world.py ne_110m_admin_0_countries.geojson

Formato: una línea por anillo de polígono: "CO lon,lat lon,lat ..." (grados con 1 decimal).
"""
import json
import sys

src = sys.argv[1]
data = json.load(open(src, encoding="utf-8"))
lines = []
for f in data["features"]:
    p = f["properties"]
    code = p.get("ISO_A2_EH") or p.get("ISO_A2")
    if not code or code == "-99":
        code = "XX"
    g = f["geometry"]
    polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    for poly in polys:
        for ring in poly:
            pts, last = [], None
            for lon, lat in ring:
                q = f"{round(lon, 1):g},{round(lat, 1):g}"
                if q != last:
                    pts.append(q)
                    last = q
            if len(pts) >= 4:
                lines.append(code + " " + " ".join(pts))
open("assets/world/countries.txt", "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
print(len(lines), "anillos")
