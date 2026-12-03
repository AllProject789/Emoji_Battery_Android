"""Recolor the LottieFiles 'cute shy bunny' onto the app's pink/lilac palette.
Usage: python -I tools/lottie/recolor_welcome.py [src.json] [dst.json]"""
import json, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "welcome_bunny_original.json")
DST = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "assets", "lottie", "welcome_bunny.json")

MAP = {  # original hex -> new hex
    "eeece9": "fffafd",  # fur cream -> warm pink-white
    "e9ded6": "f7e8f3",  # fur shade
    "90544d": "8a4a78",  # outlines/eyes brown -> plum
    "db766d": "ff6fb5",  # cheeks / ear inner -> app pink
    "eabcba": "ffc4e2",  # soft ear/paw pink
    "6e4839": "5e3560",  # dark brown -> deep plum
    "a6504a": "c04a95",
    "dfaba9": "f6b8dc",
    "2b1c16": "2a1633",  # darkest
    "cea488": "dcb4ee",  # tan -> lilac
    "e3a09c": "ffa8d2",
}

def hx(c): return "%02x%02x%02x" % tuple(round(x * 255) for x in c[:3])
def fl(h): return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]

def recolor(arr):
    # nearest palette entry within a small tolerance (source floats are not exact 8-bit values)
    best, bd = None, 0.02
    for src in MAP:
        dist = max(abs(a - b) for a, b in zip(arr[:3], fl(src)))
        if dist < bd: best, bd = src, dist
    if best:
        arr[:3] = fl(MAP[best])
        return 1
    return 0

def walk(o, stats):
    if isinstance(o, dict):
        if o.get("ty") in ("fl", "st") and isinstance(o.get("c"), dict):
            k = o["c"].get("k")
            if o["c"].get("a") == 0 and isinstance(k, list) and len(k) >= 3 and isinstance(k[0], (int, float)):
                stats[0] += recolor(k)
            elif o["c"].get("a") == 1:
                for kf in k:
                    for key in ("s", "e"):
                        v = kf.get(key)
                        if isinstance(v, list) and len(v) >= 3: stats[0] += recolor(v)
        for v in o.values(): walk(v, stats)
    elif isinstance(o, list):
        for v in o: walk(v, stats)

d = json.load(open(SRC))
stats = [0]
walk(d, stats)
os.makedirs(os.path.dirname(DST), exist_ok=True)
json.dump(d, open(DST, "w"), separators=(",", ":"))
print("recolored", stats[0], "colors ->", DST, os.path.getsize(DST), "bytes")
