"""Renders the DayLee mark (a 24-hour day: arrow ring around "24") into every icon the Android
project and the app need. Run from the repo root:  python tool/make_icons.py
Needs Pillow. The same shapes are drawn in lib/common/widgets/daylee_mark.dart.
"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

RES = Path("android/app/src/main/res")
TOP = (0x22, 0xC5, 0x7E)      # fresh green
BOTTOM = (0x04, 0x78, 0x57)   # deep emerald
S = 1024


def gradient(size):
    """Diagonal violet -> pink."""
    g = Image.new("RGB", (size, size))
    px = g.load()
    for y in range(size):
        for x in range(size):
            t = (x * 0.35 + y * 0.65) / size
            t = max(0.0, min(1.0, t))
            px[x, y] = tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3))
    return g


def mark_layer(scale=1.0, alpha=255):
    """Ring with arrow + dashed remainder around a bold "24" (1024 space)."""
    k = 3
    w = S * k
    im = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    RING = (0xD9, 0xF9, 0x9D, alpha)
    WHITE = (255, 255, 255, alpha)
    cx = cy = 512
    R, T = 320, 70

    def pt(ang, r=R):
        a = math.radians(ang)
        return (cx + (r) * math.cos(a), cy + (r) * math.sin(a))

    def sc(p):
        return (cx + (p[0] - cx) * scale) * k, (cy + (p[1] - cy) * scale) * k

    def arc(a0, a1, width, col, cap=False):
        n = max(2, int(abs(a1 - a0) * 2))
        outer = [sc(pt(a0 + (a1 - a0) * i / n, R + width / 2)) for i in range(n + 1)]
        inner = [sc(pt(a0 + (a1 - a0) * i / n, R - width / 2)) for i in range(n, -1, -1)]
        d.polygon(outer + inner, fill=col)

    # solid arc from lower right, over the left and top, into the arrow head
    arc(50, 262, T, RING)
    # arrow head (clockwise)
    base_c = pt(262)
    tip = pt(262 + 34)
    nx, ny = math.cos(math.radians(262)), math.sin(math.radians(262))
    hw = 82
    tri = [(base_c[0] + nx * hw, base_c[1] + ny * hw),
           (base_c[0] - nx * hw, base_c[1] - ny * hw), tip]
    d.polygon([sc(p) for p in tri], fill=RING)
    # dashes continuing the ring
    for c in (302, 326, 350, 12, 36):
        arc(c - 7, c + 7, T, RING)
    # the "24"
    try:
        f = ImageFont.truetype("arialbd.ttf", int(270 * scale * k))
    except OSError:
        f = ImageFont.load_default()
    d.text((cx * k, (cy + 4) * k), "24", font=f, fill=WHITE, anchor="mm")
    return im.resize((S, S), Image.LANCZOS)


def full_icon(radius=0.22):
    base = gradient(S).convert("RGBA")
    base.alpha_composite(mark_layer())
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * radius), fill=255)
    base.putalpha(mask)
    return base


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)


def main():
    icon = full_icon()
    save(icon, Path("assets/images/logo.png"), 512)

    # legacy launcher icons
    for d, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        save(icon, RES / f"mipmap-{d}" / "ic_launcher.png", px)

    # adaptive icon: gradient as foreground-safe full bleed, mark inside the 66% safe zone
    fg_bg = gradient(S).convert("RGBA")
    fg_bg.alpha_composite(mark_layer(scale=0.66))
    for d, px in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
        save(fg_bg, RES / f"drawable-{d}" / "ic_launcher_foreground.png", px)

    # transparent mark for the Android 12 splash icon
    splash = mark_layer(scale=0.62)
    badge = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(badge).ellipse([100, 100, S - 100, S - 100], fill=(0, 0, 0, 0))
    g = gradient(S).convert("RGBA")
    circ = Image.new("L", (S, S), 0)
    ImageDraw.Draw(circ).ellipse([60, 60, S - 60, S - 60], fill=255)
    g.putalpha(circ)
    g.alpha_composite(splash)
    for d, px in (("mdpi", 288), ("hdpi", 432), ("xhdpi", 576), ("xxhdpi", 864), ("xxxhdpi", 1152)):
        for folder in (f"drawable-{d}", f"drawable-night-{d}"):
            if (RES / folder).exists():
                save(g, RES / folder / "android12splash.png", px)
    print("icons written")


if __name__ == "__main__":
    main()
