"""긴박감 있는 앱 아이콘 만들기 (2026-12-06 "게임아이콘도 긴박감있게").

1) xvfb-run godot --path . -s tools/make_icon.gd -- /tmp/prince_t.png tense
2) python3 tools/make_icon_tense.py /tmp/prince_t.png <A|B|C> [--apply] [플레이 512 저장 경로]

바탕 3가지: A 붉은 노을 폭발 / B 번개 폭풍 + 빛나는 눈들 / C 불길 + 비스듬 돌격선.
--apply 면 icon.png, assets/icon/*, 플레이 512 까지 덮어써요(없으면 /tmp/tense_<변형>_512.png 만).
"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, __import__("os").path.dirname(__file__))
import make_icon as mi  # noqa: E402


def radial(s, stops):
    """stops: [(거리0~1, (r,g,b))...] 가운데에서 바깥으로."""
    bg = Image.new("RGB", (s, s))
    px = bg.load()
    c = (s - 1) / 2
    for y in range(s):
        for x in range(s):
            d = min(1.0, math.hypot(x - c, (y - c * 0.9)) / (s * 0.7))
            for i in range(len(stops) - 1):
                d0, c0 = stops[i]
                d1, c1 = stops[i + 1]
                if d <= d1:
                    t = (d - d0) / (d1 - d0) if d1 > d0 else 0
                    px[x, y] = tuple(int(c0[k] + (c1[k] - c0[k]) * max(0, t)) for k in range(3))
                    break
    return bg.convert("RGBA")


def burst(s, n, color, cy=0.5, twist=0.0):
    lay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    c = s / 2
    for k in range(n):
        a0 = (k / n) * 2 * math.pi + twist
        a1 = a0 + math.pi / n * 0.9
        d.polygon([(c, s * cy), (c + math.cos(a0) * s * 1.4, s * cy + math.sin(a0) * s * 1.4),
                   (c + math.cos(a1) * s * 1.4, s * cy + math.sin(a1) * s * 1.4)], fill=color)
    return lay


def bolt(d, x, y0, y1, w, fill, rnd):
    pts = [(x, y0)]
    y = y0
    while y < y1:
        y += (y1 - y0) / 5
        x += rnd.choice([-1, 1]) * w * 1.6
        pts.append((x, y))
    left = [(px - w / 2, py) for px, py in pts]
    right = [(px + w / 2, py) for px, py in reversed(pts)]
    d.polygon(left + right, fill=fill)


def bg_a(size):
    s = size * 2
    out = radial(s, [(0, (255, 226, 90)), (0.32, (255, 140, 30)), (0.7, (205, 38, 28)), (1.0, (70, 6, 30))])
    out.alpha_composite(burst(s, 18, (120, 10, 10, 70), 0.5, 0.2))
    return out.resize((size, size), Image.LANCZOS)


def bg_b(size):
    s = size * 2
    rnd = random.Random(7)
    out = radial(s, [(0, (120, 50, 140)), (0.5, (52, 16, 84)), (1.0, (14, 4, 34))])
    hz = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(hz).ellipse([-s * 0.2, s * 0.78, s * 1.2, s * 1.5], fill=(255, 120, 30, 230))
    out.alpha_composite(hz.filter(ImageFilter.GaussianBlur(s * 0.05)))
    g = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    bolt(gd, s * 0.22, 0, s * 0.62, s * 0.05, (255, 244, 130, 255), rnd)
    bolt(gd, s * 0.8, 0, s * 0.55, s * 0.045, (255, 244, 130, 255), rnd)
    out.alpha_composite(g.filter(ImageFilter.GaussianBlur(s * 0.02)))
    out.alpha_composite(g)
    e = ImageDraw.Draw(out)
    for ex, ey, r in [(0.1, 0.8, 0.028), (0.19, 0.86, 0.022), (0.9, 0.78, 0.028), (0.81, 0.86, 0.022), (0.5, 0.95, 0.02)]:
        for dx in (-1, 1):
            cx, cy = s * (ex + dx * 0.035), s * ey
            e.ellipse([cx - s * r, cy - s * r * 0.6, cx + s * r, cy + s * r * 0.6], fill=(255, 40, 40, 255))
    return out.resize((size, size), Image.LANCZOS)


def bg_c(size):
    s = size * 2
    out = radial(s, [(0, (255, 190, 50)), (0.4, (244, 90, 20)), (0.85, (150, 16, 24)), (1.0, (50, 4, 20))])
    out.alpha_composite(burst(s, 9, (60, 0, 10, 110), 0.5, 0.45))
    fl = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(fl)
    rnd = random.Random(3)
    for layer, col in ((0, (255, 80, 20, 255)), (1, (255, 190, 40, 255))):
        x = -s * 0.05
        pts = [(x, s)]
        while x < s * 1.05:
            h = s * (0.14 if layer == 0 else 0.08) * rnd.uniform(0.6, 1.4)
            pts += [(x + s * 0.04, s - h), (x + s * 0.08, s - h * 0.35)]
            x += s * 0.08
        pts.append((s * 1.1, s))
        d.polygon(pts, fill=col)
    out.alpha_composite(fl)
    return out.resize((size, size), Image.LANCZOS)


BG = {"A": bg_a, "B": bg_b, "C": bg_c}


def sticker_warm(prince, border):
    st = mi.sticker(prince, border)
    return st


def main():
    prince = Image.open(sys.argv[1]).convert("RGBA")
    prince = prince.crop(prince.getbbox())
    v = sys.argv[2]
    apply = "--apply" in sys.argv
    rest = [a for a in sys.argv[3:] if a != "--apply"]
    st = mi.sticker(prince, 22)

    def full(size):
        icon = BG[v](size)
        ch = mi.fit(st, int(size * 0.96))
        mi.place(icon, ch, size / 2, size * 0.53)
        return icon

    full(512).convert("RGB").save(rest[0] if rest else f"/tmp/tense_{v}_512.png")
    if not apply:
        return
    full(256).save("icon.png")
    full(192).save("assets/icon/icon-192.png")
    BG[v](432).save("assets/icon/adaptive-bg-432.png")
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    mi.place(fg, mi.fit(st, 268), 216, 222)
    fg.save("assets/icon/adaptive-fg-432.png")
    mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    sil = mi.fit(prince, 240)
    m = Image.new("RGBA", sil.size, (255, 255, 255, 255))
    m.putalpha(sil.split()[3])
    mi.place(mono, m, 216, 222)
    mono.save("assets/icon/adaptive-mono-432.png")


if __name__ == "__main__":
    main()
