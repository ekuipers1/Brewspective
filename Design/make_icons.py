"""Draws the new Brewspective alternate app icons (1024x1024, opaque PNG).

Everything is drawn at 2x (2048 px) and scaled down for smooth edges.
Palette is the app's own: Dark, Malt, Amber, Gold, Foam, Hop.
Usage: python3 -I make_icons.py <output dir>
"""
import math
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 2048
DARK, MALT = (0x12, 0x0C, 0x04), (0x2A, 0x16, 0x08)
AMBER, AMBER_DEEP = (0xEF, 0x9F, 0x27), (0xC0, 0x6B, 0x1A)
GOLD, FOAM = (0xF5, 0xC8, 0x42), (0xF7, 0xF0, 0xE0)
HOP, HOP_DEEP, HOP_LIGHT = (0x63, 0x99, 0x22), (0x1F, 0x3A, 0x0A), (0xA9, 0xD4, 0x5E)


def px(v):
    return int(round(v * S))


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def vertical_gradient(top, bottom, size=(S, S), stops=None):
    img = Image.new("RGB", size)
    d = ImageDraw.Draw(img)
    w, h = size
    for y in range(h):
        t = y / (h - 1)
        if stops:
            for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
                if t0 <= t <= t1:
                    col = lerp(c0, c1, (t - t0) / (t1 - t0))
                    break
        else:
            col = lerp(top, bottom, t)
        d.line([(0, y), (w, y)], fill=col)
    return img


def diagonal_gradient(c0, c1):
    small = Image.new("RGB", (256, 256))
    p = small.load()
    for y in range(256):
        for x in range(256):
            p[x, y] = lerp(c0, c1, (x + y) / 510)
    return small.resize((S, S), Image.BICUBIC)


def glow(base, center, radius, color, alpha, blur):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse([cx - radius[0], cy - radius[1], cx + radius[0], cy + radius[1]], fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    base.alpha_composite(layer)


def vignette(base, strength=140):
    mask = Image.new("L", base.size, 0)
    d = ImageDraw.Draw(mask)
    d.ellipse([px(-0.15), px(-0.15), px(1.15), px(1.15)], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(px(0.12)))
    dark = Image.new("RGBA", base.size, (0, 0, 0, strength))
    dark.putalpha(ImageChops.invert(mask).point(lambda v: v * strength // 255))
    base.alpha_composite(dark)


# ── Pint glass, drawn on its own transparent layer ─────────────────────────

def pint_layer(scale=1.0, foam_drip=True, seed=3):
    """A nonic pint with beer, foam head, bubbles and glass highlights."""
    L = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    top, bottom = 0.27, 0.80
    cx = 0.5

    def hw(y):  # half width of the glass at height y
        t = (y - top) / (bottom - top)
        bulge = 0.016 * math.exp(-((t - 0.16) / 0.07) ** 2)
        return (0.205 - 0.052 * t + bulge) * scale

    def sy(y):  # scale vertically around the centre
        return 0.5 + (y - 0.5) * scale

    ys = [top + (bottom - top) * i / 120 for i in range(121)]
    left = [(px(cx - hw(y)), px(sy(y))) for y in ys]
    right = [(px(cx + hw(y)), px(sy(y))) for y in reversed(ys)]
    glass = left + right

    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(glass, fill=255)

    # Beer: gold at the top, deep amber at the bottom
    foam_line = sy(0.375)
    beer = vertical_gradient(None, None, stops=[(0, GOLD), (0.42, GOLD), (0.62, AMBER), (0.80, AMBER_DEEP), (1, AMBER_DEEP)]).convert("RGBA")
    beer_mask = mask.copy()
    ImageDraw.Draw(beer_mask).rectangle([0, 0, S, px(foam_line)], fill=0)
    L.paste(beer, (0, 0), beer_mask)

    # Bubbles
    rnd = random.Random(seed)
    bub = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bub)
    for _ in range(26):
        y = rnd.uniform(foam_line + 0.04, sy(bottom) - 0.05)
        x = cx + rnd.uniform(-0.75, 0.75) * hw(y) * 0.85 / scale * scale
        r = rnd.uniform(0.005, 0.013) * scale
        bd.ellipse([px(x - r), px(y - r), px(x + r), px(y + r)], fill=(255, 240, 190, 150))
    bub_clip = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bub_clip.paste(bub, (0, 0), beer_mask)
    L.alpha_composite(bub_clip)

    # Foam head inside the glass
    foam = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(foam)
    inner = mask.copy()
    ImageDraw.Draw(inner).rectangle([0, px(foam_line), S, S], fill=0)
    foam.paste(Image.new("RGBA", (S, S), FOAM + (255,)), (0, 0), inner)
    # Wavy lower edge of the foam
    for i in range(9):
        x = cx - hw(foam_line) + (2 * hw(foam_line)) * i / 8
        r = 0.026 * scale
        fd.ellipse([px(x - r), px(foam_line - r), px(x + r), px(foam_line + r * 0.9)], fill=FOAM + (255,))
    # Domed head above the rim
    rim = sy(top)
    for i, (dx, r) in enumerate([(-0.17, 0.060), (-0.09, 0.078), (0.0, 0.088), (0.09, 0.076), (0.17, 0.058)]):
        x = cx + dx * scale
        fd.ellipse([px(x - r * scale), px(rim - r * scale * 0.95), px(x + r * scale), px(rim + r * scale * 0.9)], fill=FOAM + (255,))
    if foam_drip:
        x = cx + hw(top) - 0.012 * scale
        fd.rounded_rectangle([px(x - 0.022 * scale), px(rim), px(x + 0.022 * scale), px(rim + 0.13 * scale)], radius=px(0.022 * scale), fill=FOAM + (255,))
    foam_beer_clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(foam_beer_clip).rectangle([0, 0, S, px(foam_line + 0.03)], fill=255)
    # foam may not spill below the head except for the drip and the wavy edge
    L.alpha_composite(foam)

    # Soft shading on the foam
    shade = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shade).ellipse([px(cx - 0.20 * scale), px(rim + 0.03 * scale), px(cx + 0.24 * scale), px(rim + 0.12 * scale)], fill=(210, 180, 130, 45))
    shade = shade.filter(ImageFilter.GaussianBlur(px(0.02)))
    shade_mask = foam.getchannel("A")
    shaded = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shaded.paste(shade, (0, 0), shade_mask)
    L.alpha_composite(shaded)

    # Glass: outline and a long highlight on the left
    gl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.line(glass + [glass[0]], fill=(255, 255, 255, 95), width=px(0.010 * scale), joint="curve")
    hl = [(px(cx - hw(y) + 0.035 * scale), px(sy(y))) for y in ys[10:105]]
    gd.line(hl, fill=(255, 255, 255, 120), width=px(0.016 * scale), joint="curve")
    gd.line([(px(cx + hw(y) - 0.04 * scale), px(sy(y))) for y in ys[30:90]], fill=(255, 255, 255, 45), width=px(0.008 * scale), joint="curve")
    # Thick glass base
    by = sy(bottom)
    gd.rounded_rectangle([px(cx - hw(bottom) + 0.004), px(by - 0.035 * scale), px(cx + hw(bottom) - 0.004), px(by)], radius=px(0.014 * scale), fill=(255, 235, 200, 60))
    L.alpha_composite(gl)
    return L


def finish(img, out):
    img = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    img.save(out, "PNG", optimize=True)


# ── 1. Night Pint ──────────────────────────────────────────────────────────

def night_pint(out):
    base = vertical_gradient(MALT, DARK).convert("RGBA")
    glow(base, (px(0.5), px(0.56)), (px(0.30), px(0.34)), AMBER, 120, px(0.09))
    # Shadow under the glass
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([px(0.30), px(0.78), px(0.70), px(0.84)], fill=(0, 0, 0, 170))
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(px(0.02))))
    base.alpha_composite(pint_layer(scale=1.08))
    vignette(base, 120)
    finish(base, out)


# ── 2. Hop Cone ────────────────────────────────────────────────────────────

def petal(draw, cx, cy, w, h, fill, edge, vein):
    """A hop bract: rounded top, pointed tip at the bottom."""
    pts = []
    for i in range(41):
        a = math.pi + math.pi * i / 40              # top half of an ellipse
        pts.append((cx + w / 2 * math.cos(a), cy + h * 0.35 * math.sin(a)))
    for i in range(1, 21):                           # right side curving to the tip
        t = i / 20
        pts.append((cx + w / 2 * (1 - t) ** 1.4, cy + h * 0.65 * t))
    for i in range(1, 20):                           # left side back up
        t = 1 - i / 20
        pts.append((cx - w / 2 * (1 - t) ** 1.4, cy + h * 0.65 * t))
    draw.polygon([(px(x), px(y)) for x, y in pts], fill=fill)
    draw.line([(px(x), px(y)) for x, y in pts] + [(px(pts[0][0]), px(pts[0][1]))], fill=edge, width=px(0.006), joint="curve")
    draw.line([(px(cx), px(cy + h * 0.05)), (px(cx), px(cy + h * 0.45))], fill=vein, width=px(0.004))


def hop_cone(out):
    base = vertical_gradient(None, None, stops=[(0, (0x2E, 0x52, 0x0E)), (1, HOP_DEEP)]).convert("RGBA")
    glow(base, (px(0.5), px(0.5)), (px(0.30), px(0.36)), (0xC8, 0xE0, 0x6A), 70, px(0.10))

    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # Stem and leaf
    d.line([(px(0.5), px(0.20)), (px(0.52), px(0.15)), (px(0.56), px(0.11))], fill=(0x4E, 0x7A, 0x1A), width=px(0.018), joint="curve")
    leaf = [(0.55, 0.14), (0.63, 0.10), (0.72, 0.13), (0.66, 0.18), (0.58, 0.17)]
    d.polygon([(px(x), px(y)) for x, y in leaf], fill=(0x7D, 0xB3, 0x43))
    d.line([(px(0.56), px(0.155)), (px(0.69), px(0.135))], fill=(0x4E, 0x7A, 0x1A), width=px(0.006))

    # Rows of bracts, widest a third of the way down
    sp = 0.112
    rows = [(0.255, 1), (0.325, 2), (0.395, 3), (0.465, 4), (0.535, 3), (0.605, 2), (0.675, 3), (0.745, 2), (0.81, 1)]
    top_col, bottom_col = (0xB4, 0xDC, 0x66), (0x6C, 0xA0, 0x34)
    for ri, (y, n) in reversed(list(enumerate(rows))):
        shade = lerp(top_col, bottom_col, ri / (len(rows) - 1))
        for k in range(n):
            x = 0.5 + (k - (n - 1) / 2) * sp
            if n == 4 and k in (0, 3):
                x += 0.012 if k == 0 else -0.012
            petal(d, x, y, sp * 1.28, 0.15, shade + (255,), (0x2A, 0x4C, 0x0B, 255), lerp(shade, (255, 255, 230), 0.35) + (150,))
    # A little gold lupulin glow along the lower right edge
    base.alpha_composite(layer)
    vignette(base, 90)
    finish(base, out)


# ── 3. Bubbles ─────────────────────────────────────────────────────────────

def bubbles(out):
    base = vertical_gradient(None, None, stops=[(0, GOLD), (0.45, AMBER), (1, AMBER_DEEP)]).convert("RGBA")
    rnd = random.Random(11)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # Columns of rising bubbles, smaller further down
    for col in range(9):
        x0 = 0.06 + col * 0.11 + rnd.uniform(-0.04, 0.04)
        y = rnd.uniform(0.9, 1.0)
        top_y = rnd.uniform(0.34, 0.55)
        while y > top_y:
            r = 0.005 + (1 - y) * 0.032 * rnd.uniform(0.5, 1.2)
            x = x0 + math.sin(y * rnd.uniform(10, 22) + col) * 0.014
            d.ellipse([px(x - r), px(y - r), px(x + r), px(y + r)], outline=(255, 246, 215, 200), width=px(0.004))
            d.ellipse([px(x - r * 0.45), px(y - r * 0.6), px(x - r * 0.05), px(y - r * 0.2)], fill=(255, 255, 255, 170))
            y -= r * 2 + rnd.uniform(0.02, 0.06)
    base.alpha_composite(layer)
    # Foam head with a wavy edge
    foam = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(foam)
    fd.rectangle([0, 0, S, px(0.30)], fill=FOAM + (255,))
    for i in range(-1, 12):
        x = i * 0.1 + 0.03
        r = 0.065 + 0.02 * math.sin(i * 1.7)
        fd.ellipse([px(x - r), px(0.30 - r), px(x + r), px(0.30 + r)], fill=FOAM + (255,))
    # Shadow where foam meets beer
    sh = foam.getchannel("A").filter(ImageFilter.GaussianBlur(px(0.02)))
    shadow = Image.new("RGBA", (S, S), (0x8A, 0x4A, 0x0C, 0))
    shadow.putalpha(sh.point(lambda v: min(v, 150)))
    base.alpha_composite(shadow, (0, px(0.025)))
    base.alpha_composite(foam)
    # Foam texture: small holes
    tex = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tex)
    for _ in range(140):
        x, y = rnd.uniform(0, 1), rnd.uniform(0.02, 0.33)
        r = rnd.uniform(0.004, 0.014)
        td.ellipse([px(x - r), px(y - r), px(x + r), px(y + r)], outline=(225, 205, 165, 150), width=px(0.003))
    tex_clip = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    tex_clip.paste(tex, (0, 0), foam.getchannel("A"))
    base.alpha_composite(tex_clip)
    finish(base, out)


# ── 4. Cheers ──────────────────────────────────────────────────────────────

def cheers(out):
    base = vertical_gradient(MALT, DARK).convert("RGBA")
    glow(base, (px(0.5), px(0.30)), (px(0.26), px(0.20)), GOLD, 120, px(0.08))
    for angle, dx, seed in [(-14, -0.235, 5), (14, 0.235, 9)]:
        g = pint_layer(scale=0.74, foam_drip=False, seed=seed)
        g = g.rotate(angle, resample=Image.BICUBIC, center=(px(0.5), px(0.80)))
        base.alpha_composite(g, (px(dx), px(0.05)))
    # Splash where the glasses meet
    sp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(sp)
    for x, y, r, col in [(0.50, 0.255, 0.034, FOAM), (0.455, 0.205, 0.020, FOAM), (0.548, 0.200, 0.022, FOAM), (0.50, 0.17, 0.016, GOLD),
                         (0.42, 0.16, 0.013, GOLD), (0.585, 0.155, 0.014, GOLD), (0.47, 0.12, 0.010, FOAM), (0.535, 0.115, 0.009, FOAM),
                         (0.39, 0.22, 0.009, FOAM), (0.615, 0.215, 0.010, FOAM), (0.50, 0.09, 0.008, GOLD)]:
        y += 0.055   # sits on the foam where the rims meet
        d.ellipse([px(x - r), px(y - r), px(x + r), px(y + r)], fill=col + (255,))
    base.alpha_composite(sp)
    vignette(base, 110)
    finish(base, out)


if __name__ == "__main__":
    out = sys.argv[1]
    night_pint(f"{out}/Night Pint.png")
    hop_cone(f"{out}/Hop Cone.png")
    bubbles(f"{out}/Bubbles.png")
    cheers(f"{out}/Cheers.png")
    print("done")
