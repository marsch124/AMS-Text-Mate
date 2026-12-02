#!/usr/bin/env python3
"""Draws the AMS Text Mate app icon: flat purple Mac tile, white hand-drawn text cursor (I-beam) and
three short list lines. 24-point grid, one stroke weight, round line ends, no fill."""
import math, os, shutil, subprocess, tempfile, random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SS = 4
S = 1024 * SS
PLUM = (round(0.42 * 255), round(0.30 * 255), round(0.78 * 255), 255)
WHITE = (255, 255, 255, 255)

def render(stroke):
    random.seed(7)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    mask = Image.new("L", (S, S), 0)
    off, tile = (1024 - 824) / 2 * SS, 824 * SS
    ImageDraw.Draw(mask).rounded_rectangle([off, off, off + tile - 1, off + tile - 1], radius=185.4 * SS, fill=255)
    img.paste(Image.new("RGBA", (S, S), PLUM), (0, 0), mask)

    scale = 620 * SS / 24
    ox, oy = S / 2 - 12.25 * scale, S / 2 - 12.0 * scale
    P = lambda x, y: (ox + x * scale, oy + y * scale)
    r = stroke * scale / 2
    step = 1.5 * SS

    def dab(pt):
        d.ellipse([pt[0] - r, pt[1] - r, pt[0] + r, pt[1] + r], fill=WHITE)

    def line(a, b):
        (ax, ay), (bx, by) = P(*a), P(*b)
        n = max(1, int(math.hypot(bx - ax, by - ay) / step))
        # a slight hand wobble across the line
        nx, ny = -(by - ay), (bx - ax)
        ln = math.hypot(nx, ny) or 1
        amp = 0.05 * scale * random.choice((-1, 1))
        for i in range(n + 1):
            t = i / n
            w = amp * math.sin(math.pi * t)
            dab((ax + (bx - ax) * t + nx / ln * w, ay + (by - ay) * t + ny / ln * w))

    def arc(cx_, cy_, rad, a0, a1):
        c = P(cx_, cy_)
        R = rad * scale
        n = max(1, int(abs(a1 - a0) * math.pi / 180 * R / step))
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            dab((c[0] + R * math.cos(a), c[1] + R * math.sin(a)))

    def rrect(x0, y0, x1, y1, rad):
        arc(x1 - rad, y0 + rad, rad, -90, 0); line((x1, y0 + rad), (x1, y1 - rad))
        arc(x1 - rad, y1 - rad, rad, 0, 90); line((x1 - rad, y1), (x0 + rad, y1))
        arc(x0 + rad, y1 - rad, rad, 90, 180); line((x0, y1 - rad), (x0, y0 + rad))
        arc(x0 + rad, y0 + rad, rad, 180, 270); line((x0 + rad, y0), (x1 - rad, y0))

    line((5.4, 4.0), (5.4, 20.0))             # the text cursor
    line((3.6, 4.0), (7.2, 4.0))
    line((3.6, 20.0), (7.2, 20.0))
    line((10.5, 7.0), (21.0, 7.0))            # three list lines
    line((10.5, 12.0), (17.0, 12.0))
    line((10.5, 17.0), (19.0, 17.0))
    return img.resize((1024, 1024), Image.LANCZOS)

img = render(1.9)
heavy = render(2.5)
os.makedirs(os.path.join(ROOT, "Docs"), exist_ok=True)
os.makedirs(os.path.join(ROOT, "App", "Resources"), exist_ok=True)
img.save(os.path.join(ROOT, "Docs", "icon-1024.png"))
tmp = tempfile.mkdtemp()
iconset = os.path.join(tmp, "AppIcon.iconset")
os.makedirs(iconset)
for base in (16, 32, 128, 256, 512):
    for mult, suffix in ((1, ""), (2, "@2x")):
        px = base * mult
        (heavy if px <= 64 else img).resize((px, px), Image.LANCZOS).save(os.path.join(iconset, f"icon_{base}x{base}{suffix}.png"))
subprocess.run(["iconutil", "-c", "icns", iconset, "-o", os.path.join(ROOT, "App", "Resources", "AppIcon.icns")], check=True)
shutil.rmtree(tmp)
print("ok")
