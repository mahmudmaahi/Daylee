"""Renders the DayLee mark — the "sunrise clock": a rounded green tile holding a
cream clock face with a golden sun rising over green hills — into every icon the
Android project and the app need. Run from the repo root:

    python tool/make_icons.py            # write all icons
    python tool/make_icons.py preview out.png   # write a single 512px preview

Needs Pillow and NumPy. The same shapes are drawn in
lib/common/widgets/daylee_sun_clock.dart (keep the two in sync).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RES = Path("android/app/src/main/res")

# ── Logo palette (matches daylee_sun_clock.dart) ───────────────────────────
TILE_TOP = (0x17, 0x54, 0x3C)
TILE_BOTTOM = (0x0B, 0x36, 0x27)
CREAM = (0xF5, 0xEF, 0xE1)
INK = (0x12, 0x3A, 0x2A)
SUN = (0xE6, 0xA7, 0x33)
SUN_CORE = (0xF3, 0xC9, 0x78)
HILL_FRONT = (0x2F, 0x6A, 0x4C)
HILL_BACK = (0x5B, 0x9A, 0x74)

# Fixed, pleasant time for the static logo (classic 10:08 pose).
LOGO_TIME = (10, 8)

# Internal render resolution (supersampled, then downscaled).
M = 2048


def _lerp(a, b, x):
    return a + (b - a) * x


def _quad(p0, c, p1, n=48):
    """Sample a quadratic bezier into n+1 points."""
    out = []
    for i in range(n + 1):
        u = i / n
        iu = 1 - u
        x = iu * iu * p0[0] + 2 * iu * u * c[0] + u * u * p1[0]
        y = iu * iu * p0[1] + 2 * iu * u * c[1] + u * u * p1[1]
        out.append((x, y))
    return out


def _radial(size, center, radius, inner_rgb, outer_rgb, inner_a, outer_a):
    """RGBA array: colour/alpha lerp from centre to `radius` (clamped)."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    d = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2)
    f = np.clip(d / radius, 0.0, 1.0)
    out = np.zeros((size, size, 4), np.float32)
    for i in range(3):
        out[..., i] = _lerp(inner_rgb[i], outer_rgb[i], f)
    out[..., 3] = _lerp(inner_a, outer_a, f)
    return out


def _compose(dst, src_arr):
    """Alpha-composite an RGBA float array (0..255) onto a PIL RGBA image."""
    src = Image.fromarray(np.clip(src_arr, 0, 255).astype(np.uint8), "RGBA")
    return Image.alpha_composite(dst, src)


def render_master(time=LOGO_TIME, tile=True, rounded=True):
    """Render the full sun-clock mark at M×M and return a 1024px RGBA image.

    When [rounded] is False the tile is a full square (no corner rounding) —
    used for the adaptive-icon foreground, which bleeds to the edges so the
    launcher applies its own mask (no light border around the mark).
    """
    s = M
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))

    # ── Tile: rounded rect with a diagonal top-left→bottom-right gradient ──
    if tile:
        yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
        t = np.clip((xx + yy) / (2 * (s - 1)), 0, 1)
        grad = np.zeros((s, s, 4), np.float32)
        for i in range(3):
            grad[..., i] = _lerp(TILE_TOP[i], TILE_BOTTOM[i], t)
        grad[..., 3] = 255
        tile_img = Image.fromarray(grad.astype(np.uint8), "RGBA")
        mask = Image.new("L", (s, s), 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [0, 0, s - 1, s - 1], radius=int(s * 0.24) if rounded else 0, fill=255
        )
        img.paste(tile_img, (0, 0), mask)

    # Clock face dead-centre in the tile, so the mark reads centred in the
    # launcher's adaptive safe zone (previously y=0.47 sat slightly high).
    cc = (s * 0.5, s * 0.5)
    cr = s * 0.33
    draw = ImageDraw.Draw(img)

    # ── Clock face (cream) ────────────────────────────────────────────────
    draw.ellipse(
        [cc[0] - cr, cc[1] - cr, cc[0] + cr, cc[1] + cr], fill=CREAM
    )

    # ── Sun + hills layer, clipped to the face circle ─────────────────────
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)

    sun_r = cr * 0.46
    sun_y = _lerp(cc[1] + cr * 1.25, cc[1] + cr * 0.56, 1.0)
    sun_c = (cc[0], sun_y)

    # Soft glow.
    glow_r = sun_r * 1.9
    layer = _compose(
        layer, _radial(s, sun_c, glow_r, SUN, SUN, 0.42 * 255, 0.0)
    )
    ld = ImageDraw.Draw(layer)

    # Full sunburst of rays (hills cover the lower rays, hands sit over the
    # upper ones) — matches daylee_sun_clock.dart.
    inner = sun_r + s * 0.025
    ray_len = sun_r * 0.55
    rw = max(1, int(s * 0.014))
    ray_rgba = SUN + (int(0.85 * 255),)
    for i in range(12):
        a = (i / 12) * 2 * math.pi
        p0 = (sun_c[0] + math.cos(a) * inner, sun_c[1] + math.sin(a) * inner)
        p1 = (
            sun_c[0] + math.cos(a) * (inner + ray_len),
            sun_c[1] + math.sin(a) * (inner + ray_len),
        )
        ld.line([p0, p1], fill=ray_rgba, width=rw)
        r = rw / 2
        for p in (p0, p1):
            ld.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=ray_rgba)

    # Sun disc.
    layer = _compose(
        layer, _radial(s, sun_c, sun_r, SUN_CORE, SUN, 255, 255)
        * (_disc_mask(s, sun_c, sun_r)[..., None])
    )
    ld = ImageDraw.Draw(layer)

    # Hills over the sun.
    back = (
        [(cc[0] - cr * 1.2, cc[1] + cr * 0.55)]
        + _quad((cc[0] - cr * 1.2, cc[1] + cr * 0.55),
                (cc[0] - cr * 0.1, cc[1] + cr * 0.1),
                (cc[0] + cr * 0.5, cc[1] + cr * 0.5))
        + _quad((cc[0] + cr * 0.5, cc[1] + cr * 0.5),
                (cc[0] + cr * 0.9, cc[1] + cr * 0.75),
                (cc[0] + cr * 1.2, cc[1] + cr * 0.55))
        + [(cc[0] + cr * 1.2, cc[1] + cr * 1.3),
           (cc[0] - cr * 1.2, cc[1] + cr * 1.3)]
    )
    ld.polygon(back, fill=HILL_BACK)

    front_top = (
        _quad((cc[0] - cr * 1.2, cc[1] + cr * 0.78),
              (cc[0] - cr * 0.35, cc[1] + cr * 0.5),
              (cc[0] + cr * 0.3, cc[1] + cr * 0.8))
        + _quad((cc[0] + cr * 0.3, cc[1] + cr * 0.8),
                (cc[0] + cr * 0.8, cc[1] + cr * 1.0),
                (cc[0] + cr * 1.2, cc[1] + cr * 0.82))
    )
    front = front_top + [
        (cc[0] + cr * 1.2, cc[1] + cr * 1.3),
        (cc[0] - cr * 1.2, cc[1] + cr * 1.3),
    ]
    ld.polygon(front, fill=HILL_FRONT)
    # Ridge highlight.
    rw2 = max(1, int(s * 0.008))
    ld.line(front_top, fill=HILL_BACK + (230,), width=rw2, joint="curve")

    # Clip the whole layer to the face.
    face_mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(face_mask).ellipse(
        [cc[0] - cr, cc[1] - cr, cc[0] + cr, cc[1] + cr], fill=255
    )
    clipped = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    clipped.paste(layer, (0, 0), face_mask)
    img = Image.alpha_composite(img, clipped)
    draw = ImageDraw.Draw(img)

    # ── Tick marks ────────────────────────────────────────────────────────
    for i in range(12):
        cardinal = i % 3 == 0
        a = i * 30 * math.pi / 180
        dirx, diry = math.sin(a), -math.cos(a)
        outer = cr * 0.9
        innr = outer - cr * (0.16 if cardinal else 0.09)
        w = max(1, int(s * (0.016 if cardinal else 0.011)))
        p0 = (cc[0] + dirx * innr, cc[1] + diry * innr)
        p1 = (cc[0] + dirx * outer, cc[1] + diry * outer)
        draw.line([p0, p1], fill=INK + (217,), width=w)
        r = w / 2
        for p in (p0, p1):
            draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=INK + (217,))

    # ── Hands (fixed time) ────────────────────────────────────────────────
    hh, mm = time
    minute_target = mm * 6
    hour_target = (hh % 12) * 30 + mm * 0.5
    minute_a = minute_target * math.pi / 180
    hour_a = hour_target * math.pi / 180

    def hand(angle, length, width, color):
        dirx, diry = math.sin(angle), -math.cos(angle)
        p0 = (cc[0] - dirx * (cr * 0.06), cc[1] - diry * (cr * 0.06))
        p1 = (cc[0] + dirx * length, cc[1] + diry * length)
        w = max(1, int(width))
        draw.line([p0, p1], fill=color, width=w)
        r = w / 2
        draw.ellipse([p1[0] - r, p1[1] - r, p1[0] + r, p1[1] + r], fill=color)

    hand(hour_a, cr * 0.44, s * 0.028, INK)
    hand(minute_a, cr * 0.64, s * 0.020, INK)
    cd = s * 0.022
    draw.ellipse([cc[0] - cd, cc[1] - cd, cc[0] + cd, cc[1] + cd], fill=SUN)

    return img.resize((1024, 1024), Image.LANCZOS)


def render_tile_bg():
    """Full-bleed gradient square (the tile only, no clock) — the adaptive-icon
    background, so the mark reads as a solid green tile to the edges."""
    s = M
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    t = np.clip((xx + yy) / (2 * (s - 1)), 0, 1)
    grad = np.zeros((s, s, 4), np.float32)
    for i in range(3):
        grad[..., i] = _lerp(TILE_TOP[i], TILE_BOTTOM[i], t)
    grad[..., 3] = 255
    return Image.fromarray(grad.astype(np.uint8), "RGBA").resize(
        (1024, 1024), Image.LANCZOS
    )


def _disc_mask(size, center, radius):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    d = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2)
    return (d <= radius).astype(np.float32)


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)


def _centered(master, canvas, scale):
    """Paste `master` scaled by `scale` onto a transparent canvas×canvas image."""
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    inner = int(canvas * scale)
    m = master.resize((inner, inner), Image.LANCZOS)
    off = (canvas - inner) // 2
    out.alpha_composite(m, (off, off))
    return out


def main():
    master = render_master()  # 1024 full rounded-tile icon

    # App + README + PDF logo.
    save(master, Path("assets/images/logo.png"), 512)

    # Legacy launcher icons.
    for d, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                  ("xxhdpi", 144), ("xxxhdpi", 192)):
        save(master, RES / f"mipmap-{d}" / "ic_launcher.png", px)

    # Adaptive icon foreground: the COMPLETE logo tile (clock kept at its true
    # proportion to the tile), inset so the launcher's own zoom lands it just
    # like the in-app logo — the clock never looks oversized. The background is
    # a flat deep green that matches the tile edge, so there is no light border.
    adaptive_fg = _centered(render_master(), 1024, 0.80)
    for d, px in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216),
                  ("xxhdpi", 324), ("xxxhdpi", 432)):
        save(adaptive_fg, RES / f"drawable-{d}" / "ic_launcher_foreground.png", px)

    # Android 12 splash icon: the tile centred on transparent.
    splash = _centered(master, 1024, 0.62)
    for d, px in (("mdpi", 288), ("hdpi", 432), ("xhdpi", 576),
                  ("xxhdpi", 864), ("xxxhdpi", 1152)):
        for folder in (f"drawable-{d}", f"drawable-night-{d}"):
            if (RES / folder).exists():
                save(splash, RES / folder / "android12splash.png", px)

    print("icons written")


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "preview":
        render_master().resize((512, 512), Image.LANCZOS).save(sys.argv[2])
        print("preview written:", sys.argv[2])
    else:
        main()
