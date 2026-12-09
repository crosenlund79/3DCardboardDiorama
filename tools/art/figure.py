"""Shared anatomy helpers for the character paintings."""
from paintkit import *


def foot_shape(ankle, d, length=54, height=40, width=26, pointed=False, toe_up=0):
    """Boot / foot in 3/4 view. d = +1 toes to viewer-right, -1 to viewer-left."""
    ax, ay = ankle

    def P(u, v):
        return (ax + d * u, ay + v)
    if pointed:
        pts = [P(-width * 0.9, -height * 0.45), P(width * 0.8, -height * 0.5), P(length * 0.65, height * 0.15),
               P(length + 6, height * 0.62 - toe_up), P(length * 0.8, height), P(-width * 0.95, height)]
        return blob(pts, sharp=(3, 4, 5), tension=0.45)
    pts = [P(-width * 0.9, -height * 0.45), P(width * 0.8, -height * 0.5), P(length * 0.55, height * 0.12),
           P(length, height * 0.5 - toe_up), P(length * 0.96, height), P(-width * 0.95, height)]
    return blob(pts, sharp=(4, 5), tension=0.5)


def sole(p, ankle, d, length=54, height=40, width=26, col=hx('2a201c')):
    ax, ay = ankle
    s = taper([(ax - d * width * 0.95, ay + height - 2), (ax + d * length * 0.96, ay + height - 2)], 7, 7, cap=False)
    p.fill(s, col)


def fist(cx, cy, r=22, d=1):
    """Closed fist seen from the knuckle side."""
    def P(u, v):
        return (cx + d * u, cy + v)
    return blob([P(-r * 0.9, -r * 0.7), P(r * 0.5, -r * 0.95), P(r * 1.05, -r * 0.2), P(r * 0.9, r * 0.8),
                 P(-r * 0.2, r * 1.0), P(-r * 1.0, r * 0.4)], tension=0.6)


def knuckles(p, cx, cy, r, col, d=1):
    for k in range(3):
        y = cy - r * 0.45 + k * r * 0.42
        p.line([(cx - d * r * 0.55, y), (cx + d * r * 0.75, y + r * 0.1)], col, 1.6, 1.0, alpha=0.7)


def face_3q(p, cx, cy, s=1.0, skin=hx('c79a7a'), d=1, eyes=True, brow=hx('3a2a22'), mouth=True,
            beard=None, eye_col=hx('1c1416'), age=0.0):
    """A small, stylised 3/4 face. Returns the head path."""
    def P(u, v):
        return (cx + d * u * s, cy + v * s)
    head = blob([P(-34, -46), P(10, -54), P(38, -34), P(44, -6), P(40, 22), P(22, 50), P(-4, 58),
                 P(-30, 44), P(-42, 10), P(-44, -20)], tension=0.55)
    p.shape(head, skin, depth=16 * s, soft=6 * s, hl=0.3, core=0.12)
    # nose: lit bridge + shadow side
    nose = blob([P(14, -6), P(28, 16), P(24, 24), P(12, 22)], tension=0.6)
    p.fill(nose, shadow_of(skin, 0.45), alpha=0.6, blur=1.5)
    p.line([P(14, -4), P(22, 14), P(26, 22)], ink_of(skin), 2.0 * s, 1.2 * s, alpha=0.75)
    if eyes:
        for ex, w in ((-12, 1.0), (24, 0.8)):
            p.fill(ellipse(*P(ex, -8), 5.2 * s * w, 3.4 * s), eye_col)
            p.fill(ellipse(*P(ex - 1.2, -9.2), 1.3 * s, 1.1 * s), hx('e8dcc8'), alpha=0.8)
            p.line([P(ex - 9 * w, -19 - age * 2), P(ex + 2, -21), P(ex + 9 * w, -18)], brow, 3.4 * s, 1.4 * s)
        # eye socket shadow
        p.fill(ellipse(*P(-12, -10), 11 * s, 7 * s), shadow_of(skin, 0.5), alpha=0.25, blur=3)
    if mouth and beard is None:
        p.line([P(-2, 34), P(10, 35), P(20, 32)], shadow_of(skin, 0.85), 2.4 * s, 1.2 * s)
    if age > 0:
        p.line([P(-26, 6), P(-20, 18)], shadow_of(skin, 0.6), 1.6, 0.6, alpha=0.6)
        p.line([P(30, 4), P(32, 16)], shadow_of(skin, 0.6), 1.4, 0.6, alpha=0.6)
    return head


def cloth_folds(p, clip, lines, base, alpha=0.55, w=5.0):
    p.c.save()
    p.c.clipPath(clip, doAntiAlias=True)
    for pts in lines:
        p.line(pts, shadow_of(base, 0.85), w, 1.0, alpha=alpha, blur=1.6)
        p.line([(x + 5, y + 1) for x, y in pts], light_of(base, 0.35), w * 0.45, 0.5, alpha=alpha * 0.55, blur=1.2)
    p.c.restore()


def hatch(p, clip, x0, y0, x1, y1, col, step=7, angle=1.0, alpha=0.35, w=1.2):
    """Ink hatching inside a shape (used sparingly, in deep shadow)."""
    p.c.save()
    p.c.clipPath(clip, doAntiAlias=True)
    x = x0 - (y1 - y0)
    while x < x1:
        p.line([(x, y1), (x + (y1 - y0) * angle, y0)], col, w, w, alpha=alpha)
        x += step
    p.c.restore()
