"""Generates every environment / effect texture used by the diorama.

All textures are tileable where they need to be (Gaussian filtering with
wrap-around boundaries) and are deliberately neutral in colour: the Godot
shaders tint them per instance so a single texture serves many props.
"""
import math
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(__file__))
from paintkit import *  # noqa

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'art', 'textures')
rng = np.random.default_rng(42)


def wrap_noise(n, sigma, seed):
    r = np.random.default_rng(seed).standard_normal((n, n)).astype(np.float32)
    f = ndi.gaussian_filter(r, sigma, mode='wrap')
    return f / (f.std() + 1e-6)


def to_u8(a):
    return np.clip(a * 255, 0, 255).astype(np.uint8)


def save_rgb(a, name):
    Image.fromarray(to_u8(a), 'RGB').save(os.path.join(OUT, name), optimize=True)


def save_rgba(a, name):
    Image.fromarray(to_u8(a), 'RGBA').save(os.path.join(OUT, name), optimize=True)


def normal_from_height(h, strength=2.0):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    nz = np.ones_like(h)
    L = np.sqrt(gx * gx + gy * gy + nz * nz)
    n = np.stack([-gx / L, gy / L, nz / L], axis=-1)   # OpenGL-style (Godot)
    return n * 0.5 + 0.5


def stone():
    n = 512
    big = wrap_noise(n, 40, 1) * 0.5 + wrap_noise(n, 14, 2) * 0.35
    mid = wrap_noise(n, 4, 3)
    fine = wrap_noise(n, 0.8, 4)
    # pits: sparse dark dots
    pits = (np.random.default_rng(5).random((n, n)) > 0.9965).astype(np.float32)
    pits = ndi.gaussian_filter(pits, 1.3, mode='wrap')
    pits /= pits.max()
    # hairline cracks: thresholded ridges of a noise field
    rid = 1 - np.abs(wrap_noise(n, 10, 6))
    cracks = np.clip((rid - 0.93) / 0.07, 0, 1) * (wrap_noise(n, 30, 7) > 0.4)
    h = 0.5 + big * 0.12 + mid * 0.05 + fine * 0.025 - pits * 0.35 - cracks * 0.25
    val = 0.52 + big * 0.07 + mid * 0.04 + fine * 0.03 - pits * 0.25 - cracks * 0.22
    # lichen / grime tints, very subtle
    warm = wrap_noise(n, 22, 8)
    rgb = np.stack([val * (1 + 0.03 * warm), val, val * (1 - 0.03 * warm)], axis=-1)
    save_rgb(np.clip(rgb, 0, 1), 'stone_albedo.png')
    save_rgb(normal_from_height(h, 6.0), 'stone_normal.png')


def wood():
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    warp = wrap_noise(n, 18, 11) * 6 + wrap_noise(n, 5, 12) * 1.2
    # grain runs along V (y); rings vary along x
    rings = np.sin((x + warp * 3) / n * 2 * math.pi * 22)
    streak = ndi.gaussian_filter(np.random.default_rng(13).standard_normal((n, n)).astype(np.float32), (24, 0.8), mode='wrap')
    streak /= streak.std()
    val = 0.55 + rings * 0.06 + streak * 0.05 + wrap_noise(n, 30, 14) * 0.05
    # a couple of knots
    for (kx, ky, r) in ((120, 300, 14), (380, 90, 10)):
        d = np.sqrt(((x - kx + n / 2) % n - n / 2) ** 2 * 1.0 + (((y - ky + n / 2) % n - n / 2) * 0.45) ** 2)
        val -= np.exp(-(d / r) ** 2) * 0.18
        val += np.sin(d / 3.0) * np.exp(-(d / (r * 2.2)) ** 2) * 0.04
    rgb = np.stack([val * 1.0, val * 0.82, val * 0.62], axis=-1)
    save_rgb(np.clip(rgb, 0, 1), 'wood_albedo.png')
    save_rgb(normal_from_height(rings * 0.05 + streak * 0.04 - (val < 0.42) * 0.05, 5.0), 'wood_normal.png')


def card_edge():
    w, h = 256, 32
    y = np.linspace(0, 1, h)[:, None]
    core = 0.42 + 0.06 * np.sin(y * 40)
    rgb = np.zeros((h, w, 3), np.float32)
    rgb[...] = np.array([0.46, 0.42, 0.37]) * (core / 0.42)[..., None]
    fib = ndi.gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), (0.5, 6), mode='wrap')
    rgb *= (1 + 0.08 * fib / fib.std())[..., None]
    # printed skins (front and back) are thin cream layers
    for rows in (slice(0, 4), slice(h - 4, h)):
        rgb[rows] = np.array([0.86, 0.82, 0.73])
    rgb[4:6] *= 0.8
    rgb[h - 6:h - 4] *= 0.8
    save_rgb(np.clip(rgb, 0, 1), 'card_edge.png')


def ritual_circle():
    n = 1024
    p = Painter(n, n)
    c = n / 2
    col = (235, 245, 240)
    for r, w in ((470, 6), (448, 3), (330, 4), (312, 2), (150, 3)):
        p.stroke(ellipse(c, c, r, r), col, w, alpha=0.95)
    # seven-pointed star
    pts = [(c + math.cos(-math.pi / 2 + k * 2 * math.pi / 7) * 312, c + math.sin(-math.pi / 2 + k * 2 * math.pi / 7) * 312)
           for k in range(7)]
    star = skia.Path()
    for k in range(8):
        q = pts[(k * 3) % 7]
        star.moveTo(*q) if k == 0 else star.lineTo(*q)
    p.stroke(star, col, 3.5, alpha=0.9)
    # rune ring: procedural glyphs from short strokes
    gr = np.random.default_rng(77)
    for k in range(36):
        a = k / 36 * 2 * math.pi
        gx, gy = c + math.cos(a) * 389, c + math.sin(a) * 389
        p.c.save()
        p.c.translate(gx, gy)
        p.c.rotate(math.degrees(a) + 90)
        for s in range(3):
            x0, y0 = gr.uniform(-16, 16), gr.uniform(-22, 22)
            x1, y1 = x0 + gr.uniform(-18, 18), y0 + gr.uniform(-20, 20)
            if gr.random() < 0.3:
                p.stroke(ellipse(x0, y0, 6, 6), col, 3.2)
            else:
                p.line([(x0, y0), (x1, y1)], col, 4.2, 3.2)
        p.c.restore()
    # small runes on star points
    for (x, y) in pts:
        p.stroke(ellipse(x, y, 22, 22), col, 3)
        p.fill(ellipse(x, y, 6, 6), col)
    # central sigil
    p.line([(c, c - 120), (c, c + 120)], col, 4, 4)
    p.line([(c - 80, c - 40), (c + 80, c + 60)], col, 3, 3)
    p.stroke(ellipse(c, c, 46, 46), col, 3)
    img = p.image().astype(np.float32) / 255.0
    a = img[..., 3]
    # chalk-like breakup so it reads as hand-drawn on stone
    brk = wrap_noise(n, 2.0, 91) * 0.5 + wrap_noise(n, 12, 92) * 0.5
    a = a * np.clip(0.75 + brk * 0.35, 0, 1)
    glow = ndi.gaussian_filter(a, 10) * 1.6
    out = np.zeros((n, n, 4), np.float32)
    out[..., 0] = np.clip(a + glow * 0.0, 0, 1)
    out[..., 1] = np.clip(glow, 0, 1)
    out[..., 2] = 0
    out[..., 3] = np.clip(np.maximum(a, glow * 0.5), 0, 1)
    save_rgba(out, 'ritual_circle.png')


def blob_shadow():
    n = 128
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    d = np.sqrt((x - n / 2 + 0.5) ** 2 + (y - n / 2 + 0.5) ** 2) / (n / 2)
    a = np.clip(1 - d, 0, 1) ** 1.6
    out = np.zeros((n, n, 4), np.float32)
    out[..., 3] = a
    save_rgba(out, 'blob_shadow.png')


def soft_particle():
    n = 64
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    d = np.sqrt((x - n / 2 + 0.5) ** 2 + (y - n / 2 + 0.5) ** 2) / (n / 2)
    nz = ndi.gaussian_filter(rng.standard_normal((n, n)).astype(np.float32), 3)
    a = np.clip(1 - d, 0, 1) ** 1.5 * np.clip(0.8 + nz / nz.std() * 0.25, 0, 1)
    out = np.ones((n, n, 4), np.float32)
    out[..., 3] = a
    save_rgba(out, 'soft_particle.png')


def cobweb():
    n = 512
    p = Painter(n, n)
    col = (235, 235, 230)
    o = (0, 0)
    spokes = []
    for k in range(9):
        a = (k / 8) * (math.pi / 2) + rng.uniform(-0.05, 0.05)
        L = rng.uniform(380, 500)
        spokes.append((a, L))
        p.line([o, (math.cos(a) * L * 0.5, math.sin(a) * L * 0.5 + 6), (math.cos(a) * L, math.sin(a) * L)],
               col, 2.0, 0.8, alpha=0.8)
    for r in np.arange(40, 470, 34):
        pts = []
        for a, L in spokes:
            rr = min(r * rng.uniform(0.92, 1.05), L)
            pts.append((math.cos(a) * rr, math.sin(a) * rr))
        for i in range(len(pts) - 1):
            a0, b0 = pts[i], pts[i + 1]
            mid = ((a0[0] + b0[0]) / 2 * 0.93, (a0[1] + b0[1]) / 2 * 0.93)
            p.line([a0, mid, b0], col, 1.4, 1.4, alpha=0.6)
    # dust clumps
    for k in range(30):
        a = rng.uniform(0, math.pi / 2)
        r = rng.uniform(20, 300)
        p.fill(ellipse(math.cos(a) * r, math.sin(a) * r, 3, 2), (220, 218, 210), alpha=0.5, blur=1.5)
    img = p.image().astype(np.float32) / 255.0
    img[..., :3] = 0.92
    save_rgba(img, 'cobweb.png')


def banner(name, field, charge, seed):
    w, h = 256, 640
    p = Painter(w, h)
    body = poly([(8, 30), (248, 30), (248, 560), (200, 610), (168, 580), (128, 630), (88, 582), (56, 612),
                 (8, 560)])
    p.shape(body, field, depth=18, soft=10, hl=0.2, ink=False, vol=0.25)
    p.c.save()
    p.c.clipPath(body)
    # border
    p.stroke(rect(22, 44, 234, 700), (190, 160, 100), 8, alpha=0.9)
    charge(p)
    # folds
    for x in (60, 128, 196):
        p.line([(x, 30), (x + 4, 300), (x - 2, 620)], (0, 0, 0), 26, 18, alpha=0.18, blur=10)
        p.line([(x + 22, 30), (x + 26, 300), (x + 20, 620)], (255, 240, 210), 10, 6, alpha=0.08, blur=8)
    p.c.restore()
    # rod
    p.shape(rect(0, 18, 256, 36, 8), (90, 64, 40), depth=6, ink_w=2)
    img = gouache(p.image(), seed=seed, strength=1.4)
    img = grade_art(img, desat=0.2, foot_dark=0.25, seed=seed)
    # wear holes
    a = img[..., 3].astype(np.float32)
    holes = wrap_noise(w if w > h else h, 6, seed)[:h, :w] > 2.4
    a[holes] = 0
    img[..., 3] = a.astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(os.path.join(OUT, name), optimize=True)


def charge_eye(p):
    gold = (196, 160, 90)
    p.stroke(ellipse(128, 250, 70, 70), gold, 7)
    p.fill(blob([(60, 250), (128, 210), (196, 250), (128, 290)], sharp=(0, 2)), gold)
    p.fill(ellipse(128, 250, 22, 22), (60, 20, 24))
    for k in range(12):
        a = k / 12 * 2 * math.pi
        p.line([(128 + math.cos(a) * 82, 250 + math.sin(a) * 82), (128 + math.cos(a) * 104, 250 + math.sin(a) * 104)],
               gold, 6, 2)
    p.line([(128, 360), (128, 520)], gold, 6, 2)
    p.line([(98, 420), (158, 420)], gold, 5, 5)


def charge_skull(p):
    bone = (214, 204, 178)
    p.fill(blob([(84, 230), (128, 190), (172, 230), (168, 290), (150, 310), (106, 310), (88, 290)]), bone)
    p.fill(ellipse(108, 258, 14, 16), (30, 20, 30))
    p.fill(ellipse(148, 258, 14, 16), (30, 20, 30))
    p.fill(poly([(128, 278), (120, 296), (136, 296)]), (30, 20, 30))
    for k in range(5):
        p.fill(rect(108 + k * 9, 306, 114 + k * 9, 322), bone)
    for a in (-1, 1):
        p.line([(128 - 90 * a, 380), (128 + 90 * a, 480)], bone, 12, 12)


def straw():
    n = 512
    p = Painter(n, n)
    g = np.random.default_rng(5)
    for k in range(900):
        x, y = g.uniform(-20, n + 20), g.uniform(-20, n + 20)
        a = g.uniform(0, math.pi)
        L = g.uniform(30, 90)
        col = mix((196, 170, 104), (132, 110, 60), g.random())
        p.line([(x, y), (x + math.cos(a) * L * 0.5, y + math.sin(a) * L * 0.5 + g.uniform(-4, 4)),
                (x + math.cos(a) * L, y + math.sin(a) * L)], col, g.uniform(2, 4), 1.2, alpha=0.95)
        p.line([(x + 1, y + 1), (x + math.cos(a) * L, y + math.sin(a) * L + 1)], (60, 46, 28), 1.0, 0.6, alpha=0.35)
    img = p.image()
    save_rgba(img.astype(np.float32) / 255.0, 'straw.png')


def parchment():
    w, h = 512, 512
    base = np.array([0.80, 0.72, 0.56])
    nz = wrap_noise(w, 20, 61) * 0.5 + wrap_noise(w, 3, 62) * 0.3
    rgb = base[None, None, :] * (1 + 0.06 * nz[..., None])
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / 60.0
    rgb *= np.clip(0.75 + edge * 0.25, 0.75, 1)[..., None]
    p = Painter(w, h)
    g = np.random.default_rng(3)
    for row in range(14):
        yy = 60 + row * 28
        x0 = 60
        while x0 < 440:
            L = g.uniform(12, 50)
            p.line([(x0, yy + g.uniform(-1, 1)), (x0 + L, yy + g.uniform(-1, 1))], (60, 40, 30), 2.4, 2.0, alpha=0.75)
            x0 += L + g.uniform(6, 12)
    # a small diagram
    p.stroke(ellipse(380, 420, 40, 40), (110, 30, 24), 2.5)
    p.line([(340, 420), (420, 420)], (110, 30, 24), 2, 2)
    ink = p.image().astype(np.float32) / 255.0
    a = ink[..., 3:4]
    rgb = rgb * (1 - a) + ink[..., :3] * a
    save_rgb(np.clip(rgb, 0, 1), 'parchment.png')


def spark():
    n = 64
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    d = np.sqrt((x - n / 2 + 0.5) ** 2 + (y - n / 2 + 0.5) ** 2) / (n / 2)
    a = np.clip(1 - d, 0, 1) ** 3
    out = np.ones((n, n, 4), np.float32)
    out[..., 3] = a
    save_rgba(out, 'spark.png')


def book_spines():
    """Atlas of 8 painted book spines (used by the bookshelf props)."""
    w, h = 512, 256
    p = Painter(w, h)
    cols = [(92, 38, 32), (40, 56, 72), (60, 70, 44), (98, 74, 44), (52, 36, 52), (120, 96, 60), (36, 48, 44),
            (110, 54, 36)]
    for i, c in enumerate(cols):
        x0 = i * 64
        p.shape(rect(x0 + 2, 2, x0 + 62, 254, 4), c, depth=10, soft=5, hl=0.35, ink_w=2.0, vol=0.4)
        for yb in (30, 220):
            p.fill(rect(x0 + 4, yb, x0 + 60, yb + 8), (190, 160, 96), alpha=0.85)
        p.fill(rect(x0 + 16, 90, x0 + 48, 150, 3), (210, 196, 160), alpha=0.6)
    img = gouache(p.image(), seed=5)
    save_rgba(img.astype(np.float32) / 255.0, 'book_spines.png')


def main():
    os.makedirs(OUT, exist_ok=True)
    stone()
    wood()
    card_edge()
    ritual_circle()
    blob_shadow()
    soft_particle()
    cobweb()
    banner('banner_eye.png', (82, 30, 34), charge_eye, 3)
    banner('banner_skull.png', (40, 44, 58), charge_skull, 4)
    straw()
    parchment()
    spark()
    book_spines()


if __name__ == '__main__':
    main()
