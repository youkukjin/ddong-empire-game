"""앱 아이콘 만들기 (2026-12-01 "게임 아이콘 더 끌리게").

1) xvfb-run godot --path . -s tools/make_icon.gd -- /tmp/prince.png   (투명 바탕 왕자 그림)
2) python3 tools/make_icon.py /tmp/prince.png <플레이 512 저장 경로(선택)>

파란 하늘 + 햇살 바탕에 흰 스티커 테두리를 두른 웃는 똥 왕자를 크게 넣어요.
만드는 것: icon.png(게임 아이콘 256), assets/icon/icon-192.png, adaptive-bg/fg/mono-432.png, 플레이 512.
"""
import math
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SKY_IN = (120, 214, 255)
SKY_OUT = (24, 120, 222)
RAY = (255, 255, 255, 55)


def background(size: int) -> Image.Image:
    """가운데가 밝은 파란 하늘 + 빙 둘러 퍼지는 햇살."""
    s = size * 2
    bg = Image.new("RGB", (s, s))
    px = bg.load()
    c = (s - 1) / 2
    for y in range(s):
        for x in range(s):
            d = min(1.0, math.hypot(x - c, y - c) / (s * 0.72))
            px[x, y] = tuple(int(SKY_IN[i] + (SKY_OUT[i] - SKY_IN[i]) * d) for i in range(3))
    rays = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(rays)
    n = 14
    r = s
    cy = s * 0.46
    for k in range(n):
        a0 = (k / n) * 2 * math.pi
        a1 = a0 + math.pi / n
        d.polygon([(c, cy), (c + math.cos(a0) * r, cy + math.sin(a0) * r), (c + math.cos(a1) * r, cy + math.sin(a1) * r)], fill=RAY)
    glow = Image.new("L", (s, s), 0)
    ImageDraw.Draw(glow).ellipse([c - s * 0.36, cy - s * 0.36, c + s * 0.36, cy + s * 0.36], fill=120)
    glow = glow.filter(ImageFilter.GaussianBlur(s * 0.08))
    out = bg.convert("RGBA")
    out.alpha_composite(rays)
    out = Image.composite(Image.new("RGBA", (s, s), (255, 250, 210, 255)), out, glow)
    return out.resize((size, size), Image.LANCZOS)


def sticker(prince: Image.Image, border: int) -> Image.Image:
    """흰 스티커 테두리 + 아래로 살짝 진 그림자."""
    a = prince.split()[3].point(lambda v: 255 if v > 40 else 0)
    w, h = prince.size
    pad = border * 3
    canvas = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    big = Image.new("L", canvas.size, 0)
    big.paste(a, (pad, pad))
    edge = big.filter(ImageFilter.MaxFilter(border * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2))
    shadow = edge.filter(ImageFilter.GaussianBlur(border * 0.9)).point(lambda v: int(v * 0.45))
    sh = Image.new("RGBA", canvas.size, (10, 40, 90, 0))
    sh.putalpha(ImageChops.offset(shadow, 0, int(border * 0.9)))
    canvas.alpha_composite(sh)
    white = Image.new("RGBA", canvas.size, (255, 255, 255, 0))
    white.putalpha(edge)
    canvas.alpha_composite(white)
    canvas.alpha_composite(prince, (pad, pad))
    return canvas


def fit(img: Image.Image, box: int) -> Image.Image:
    bb = img.getbbox()
    img = img.crop(bb)
    k = box / max(img.size)
    return img.resize((max(1, int(img.width * k)), max(1, int(img.height * k))), Image.LANCZOS)


def place(base: Image.Image, img: Image.Image, cx: float, cy: float) -> None:
    base.alpha_composite(img, (int(cx - img.width / 2), int(cy - img.height / 2)))


def full_icon(st: Image.Image, size: int) -> Image.Image:
    icon = background(size)
    ch = fit(st, int(size * 0.96))
    place(icon, ch, size / 2, size * 0.52)
    return icon


def main() -> None:
    prince = Image.open(sys.argv[1]).convert("RGBA")
    prince = prince.crop(prince.getbbox())
    st = sticker(prince, 22)

    full_icon(st, 512).convert("RGB").save(sys.argv[2] if len(sys.argv) > 2 else "/tmp/icon-512.png")
    full_icon(st, 256).save("icon.png")
    full_icon(st, 192).save("assets/icon/icon-192.png")
    # 안드로이드 적응형 아이콘: 바탕은 하늘, 앞은 왕자(가운데 안전 구역 안에 크게)
    background(432).save("assets/icon/adaptive-bg-432.png")
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    place(fg, fit(st, 268), 216, 220)
    fg.save("assets/icon/adaptive-fg-432.png")
    mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    sil = fit(prince, 240)
    m = Image.new("RGBA", sil.size, (255, 255, 255, 255))
    m.putalpha(sil.split()[3])
    place(mono, m, 216, 222)
    mono.save("assets/icon/adaptive-mono-432.png")


if __name__ == "__main__":
    main()
