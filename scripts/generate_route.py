import math, sys
# Fictional 100-mile loop. Shape: ellipse with gentle wiggles, scaled to exactly 100 miles.
lat0, lon0 = 43.00, -89.75
def hav(a, b):
    r = 3958.7613
    dlat = math.radians(b[0]-a[0]); dlon = math.radians(b[1]-a[1])
    h = math.sin(dlat/2)**2 + math.cos(math.radians(a[0]))*math.cos(math.radians(b[0]))*math.sin(dlon/2)**2
    return 2*r*math.asin(min(1, math.sqrt(h)))
def shape(scale, n=800):
    pts = []
    for i in range(n+1):
        t = 2*math.pi*i/n
        rx, ry = 0.30*scale, 0.20*scale
        w = 1 + 0.06*math.sin(7*t) + 0.03*math.sin(13*t)
        pts.append((lat0 + ry*w*math.sin(t), lon0 + rx*w*(1-math.cos(t)) / math.cos(math.radians(lat0)) * 0.9))
    return pts
def length(p): return sum(hav(p[i-1], p[i]) for i in range(1, len(p)))
s = 1.0
for _ in range(30):
    s *= 100.0/length(shape(s))
pts = shape(s)
cum = [0.0]
for i in range(1, len(pts)): cum.append(cum[-1]+hav(pts[i-1], pts[i]))
def at(m):
    for i in range(1, len(pts)):
        if cum[i] >= m:
            t = (m-cum[i-1])/(cum[i]-cum[i-1]); a, b = pts[i-1], pts[i]
            return (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t)
stops = [(18, "Stop 1: Curd Corner"), (36, "Stop 2: Barn Swallow Park"), (54, "Stop 3: Old Creamery"),
         (72, "Stop 4: Two Silos"), (88, "Stop 5: Last Wheel Rest")]
out = ['<?xml version="1.0" encoding="UTF-8"?>',
       '<gpx version="1.1" creator="SAG Wagon (made-up route)" xmlns="http://www.topografix.com/GPX/1/1">',
       '  <metadata><name>Cheddar Crossing 100 (placeholder route)</name>'
       '<desc>Fictional event and made-up route for the SAG Wagon demo. Not a real ride.</desc></metadata>']
for m, name in stops:
    la, lo = at(m)
    out.append(f'  <wpt lat="{la:.6f}" lon="{lo:.6f}"><name>{name}</name></wpt>')
out.append('  <trk><name>Cheddar Crossing 100</name><trkseg>')
for la, lo in pts[::2]:
    out.append(f'    <trkpt lat="{la:.6f}" lon="{lo:.6f}"/>')
out.append('  </trkseg></trk>\n</gpx>')
open(sys.argv[1], 'w').write("\n".join(out)+"\n")
print("total", length(pts[::2]), "mile62.4", at(62.4))
