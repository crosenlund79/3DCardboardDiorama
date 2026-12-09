"""
paintkit — a tiny procedural illustration toolkit built on Skia.

Every character in the diorama is "painted" from code: smooth closed shapes
(Catmull-Rom splines) are filled with a flat base colour, then given a soft
form shadow on the side facing away from the light, a warm rim highlight on
the lit side, and a dark ink contour.  A final numpy pass adds gouache
blotches and paper grain so the result reads like printed illustration
rather than vector clip-art.

The light always comes from the upper-left of the *final* image.  When a
back view is drawn through a mirrored canvas (so that front-view
coordinates can be reused) the painter flips its light offsets so the
lighting stays consistent.
"""
from __future__ import annotations

import math
import colorsys
import numpy as np
import skia

# ----------------------------------------------------------------------------
# colour helpers
# ----------------------------------------------------------------------------

def hx(s: str):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def adjust(c, dl=0.0, ds=0.0, dh=0.0):
    r, g, b = [x / 255.0 for x in c]
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    h = (h + dh) % 1.0
    l = min(1, max(0, l + dl))
    s = min(1, max(0, s + ds))
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return (int(r * 255), int(g * 255), int(b * 255))


INK = (28, 22, 24)
SHADOW_TINT = (38, 34, 62)      # cool, slightly violet shadows
LIGHT_TINT = (255, 236, 200)    # warm highlights


def shadow_of(c, k=0.5):
    return mix(c, SHADOW_TINT, k)


def light_of(c, k=0.35):
    return mix(c, LIGHT_TINT, k)


def ink_of(c):
    return mix(INK, c, 0.18)


def C(c, a=1.0):
    return skia.Color(int(c[0]), int(c[1]), int(c[2]), int(max(0, min(1, a)) * 255))


# ----------------------------------------------------------------------------
# geometry helpers
# ----------------------------------------------------------------------------

def _catmull(points, closed, tension=0.5):
    """Return list of cubic bezier segments (p0, c1, c2, p1)."""
    n = len(points)
    segs = []
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = points[(i - 1) % n] if (closed or i > 0) else points[i]
        p1 = points[i]
        p2 = points[(i + 1) % n]
        p3 = points[(i + 2) % n] if (closed or i + 2 < n) else points[(i + 1) % n]
        t = tension / 3.0 * 2.0
        c1 = (p1[0] + (p2[0] - p0[0]) * t / 2, p1[1] + (p2[1] - p0[1]) * t / 2)
        c2 = (p2[0] - (p3[0] - p1[0]) * t / 2, p2[1] - (p3[1] - p1[1]) * t / 2)
        segs.append((p1, c1, c2, p2))
    return segs


def blob(points, sharp=(), tension=0.5):
    """Closed smooth shape through points. Indices listed in `sharp` become corners."""
    pts = [tuple(p) for p in points]
    path = skia.Path()
    if not sharp:
        segs = _catmull(pts, True, tension)
        path.moveTo(*segs[0][0])
        for p1, c1, c2, p2 in segs:
            path.cubicTo(*c1, *c2, *p2)
        path.close()
        return path
    # with sharp corners: split into open runs between corners
    n = len(pts)
    sharp = sorted(set(i % n for i in sharp))
    path.moveTo(*pts[sharp[0]])
    for k, si in enumerate(sharp):
        ei = sharp[(k + 1) % len(sharp)]
        run = []
        i = si
        while True:
            run.append(pts[i])
            if i == ei and len(run) > 1:
                break
            i = (i + 1) % n
            if i == ei:
                run.append(pts[i])
                break
        if len(run) == 2:
            path.lineTo(*run[1])
        else:
            for p1, c1, c2, p2 in _catmull(run, False, tension):
                path.cubicTo(*c1, *c2, *p2)
    path.close()
    return path


def poly(points):
    path = skia.Path()
    path.moveTo(*points[0])
    for p in points[1:]:
        path.lineTo(*p)
    path.close()
    return path


def curve(points, tension=0.5):
    pts = [tuple(p) for p in points]
    path = skia.Path()
    path.moveTo(*pts[0])
    if len(pts) == 2:
        path.lineTo(*pts[1])
        return path
    for p1, c1, c2, p2 in _catmull(pts, False, tension):
        path.cubicTo(*c1, *c2, *p2)
    return path


def sample_curve(points, n=48, tension=0.5):
    pts = [tuple(p) for p in points]
    if len(pts) == 2:
        return [(pts[0][0] + (pts[1][0] - pts[0][0]) * t, pts[0][1] + (pts[1][1] - pts[0][1]) * t)
                for t in np.linspace(0, 1, n)]
    out = []
    segs = _catmull(pts, False, tension)
    per = max(2, n // len(segs))
    for si, (p0, c1, c2, p1) in enumerate(segs):
        for t in np.linspace(0, 1, per, endpoint=(si == len(segs) - 1)):
            u = 1 - t
            x = u ** 3 * p0[0] + 3 * u * u * t * c1[0] + 3 * u * t * t * c2[0] + t ** 3 * p1[0]
            y = u ** 3 * p0[1] + 3 * u * u * t * c1[1] + 3 * u * t * t * c2[1] + t ** 3 * p1[1]
            out.append((x, y))
    return out


def taper(points, w0, w1, wmid=None, n=48, tension=0.5, cap=True):
    """A filled stroke along a smooth curve whose width varies from w0 to w1."""
    s = sample_curve(points, n, tension)
    m = len(s)
    left, right = [], []
    for i, (x, y) in enumerate(s):
        t = i / (m - 1)
        if wmid is None:
            w = w0 + (w1 - w0) * t
        else:
            w = (w0 + (wmid - w0) * (t / 0.5)) if t < 0.5 else (wmid + (w1 - wmid) * ((t - 0.5) / 0.5))
        a = s[max(0, i - 1)]
        b = s[min(m - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / L, dx / L
        left.append((x + nx * w / 2, y + ny * w / 2))
        right.append((x - nx * w / 2, y - ny * w / 2))
    path = skia.Path()
    path.moveTo(*left[0])
    for p in left[1:]:
        path.lineTo(*p)
    for p in reversed(right):
        path.lineTo(*p)
    path.close()
    path = skia.Simplify(path) or path
    if cap:
        for (cx, cy), w in ((s[0], w0), (s[-1], w1)):
            if w > 1.5:
                c = skia.Path()
                c.addCircle(cx, cy, w / 2)
                path = skia.Op(path, c, skia.PathOp.kUnion_PathOp) or path
    return path


def stroke_path(points, widths, n=60, tension=0.5):
    """A single smooth limb through several joints, widths given per joint."""
    s = sample_curve(points, n, tension)
    m = len(s)
    # cumulative length to place joint widths
    import bisect
    seg = [0.0]
    for i in range(1, len(points)):
        seg.append(seg[-1] + math.hypot(points[i][0] - points[i - 1][0], points[i][1] - points[i - 1][1]))
    tot = seg[-1] or 1.0
    left, right = [], []
    for i, (x, y) in enumerate(s):
        t = i / (m - 1) * tot
        j = min(len(seg) - 2, max(0, bisect.bisect_right(seg, t) - 1))
        u = (t - seg[j]) / max(1e-6, seg[j + 1] - seg[j])
        u = u * u * (3 - 2 * u)
        w = widths[j] * (1 - u) + widths[j + 1] * u
        a = s[max(0, i - 1)]
        b = s[min(m - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / L, dx / L
        left.append((x + nx * w / 2, y + ny * w / 2))
        right.append((x - nx * w / 2, y - ny * w / 2))
    path = skia.Path()
    path.moveTo(*left[0])
    for p in left[1:]:
        path.lineTo(*p)
    for p in reversed(right):
        path.lineTo(*p)
    path.close()
    path = skia.Simplify(path) or path
    for (cx, cy), w in ((s[0], widths[0]), (s[-1], widths[-1])):
        c = skia.Path()
        c.addCircle(cx, cy, w / 2)
        path = skia.Op(path, c, skia.PathOp.kUnion_PathOp) or path
    return path


def limb(a, b, w0, w1, bulge=0.0):
    """Tapered capsule between two joints, optionally bulging (muscle) mid-way."""
    mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    wm = (w0 + w1) / 2 * (1 + bulge)
    return taper([a, mid, b], w0, w1, wmid=wm, n=24)


def ellipse(cx, cy, rx, ry, rot=0.0):
    p = skia.Path()
    p.addOval(skia.Rect.MakeLTRB(cx - rx, cy - ry, cx + rx, cy + ry))
    if rot:
        m = skia.Matrix()
        m.setRotate(rot, cx, cy)
        p.transform(m)
    return p


def rect(x0, y0, x1, y1, r=0.0):
    p = skia.Path()
    if r:
        p.addRRect(skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(x0, y0, x1, y1), r, r))
    else:
        p.addRect(skia.Rect.MakeLTRB(x0, y0, x1, y1))
    return p


def moved(path, dx, dy):
    p = skia.Path(path)
    p.offset(dx, dy)
    return p


def rotated(path, deg, cx, cy):
    p = skia.Path(path)
    m = skia.Matrix()
    m.setRotate(deg, cx, cy)
    p.transform(m)
    return p


def union(*paths):
    out = skia.Path(paths[0])
    for p in paths[1:]:
        out = skia.Op(out, p, skia.PathOp.kUnion_PathOp) or out
    return out


def diff(a, b):
    return skia.Op(a, b, skia.PathOp.kDifference_PathOp) or skia.Path()


def inter(a, b):
    return skia.Op(a, b, skia.PathOp.kIntersect_PathOp) or skia.Path()


# ----------------------------------------------------------------------------
# painter
# ----------------------------------------------------------------------------

class Painter:
    def __init__(self, w, h, mirrored=False):
        self.w, self.h = w, h
        self.surface = skia.Surface(w, h)
        self.c = self.surface.getCanvas()
        self.c.clear(skia.ColorTRANSPARENT)
        self.mirrored = mirrored
        if mirrored:
            self.c.translate(w, 0)
            self.c.scale(-1, 1)
        # direction *away* from the light, in final-image space
        self.away = (1.0, 0.85)

    # light offsets in local (possibly mirrored) coordinates
    def _away(self, k):
        ax, ay = self.away
        if self.mirrored:
            ax = -ax
        return ax * k, ay * k

    def fill(self, path, color, alpha=1.0, blur=0.0, mode=None):
        p = skia.Paint(AntiAlias=True, Color=C(color, alpha))
        if blur > 0:
            p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
        if mode is not None:
            p.setBlendMode(mode)
        self.c.drawPath(path, p)

    def stroke(self, path, color, width, alpha=1.0, blur=0.0):
        p = skia.Paint(AntiAlias=True, Color=C(color, alpha), Style=skia.Paint.kStroke_Style,
                       StrokeWidth=width, StrokeJoin=skia.Paint.kRound_Join, StrokeCap=skia.Paint.kRound_Cap)
        if blur > 0:
            p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
        self.c.drawPath(path, p)

    def shape(self, path, base, shade=0.72, depth=16, soft=7.0, hl=0.34, hl_depth=7,
              ink=True, ink_w=2.6, ink_col=None, gloss=0.0, grad=0.26, core=0.18, vol=0.3):
        """Fill a shape with painterly form shading."""
        base = tuple(base)
        self.fill(path, base)
        self.c.save()
        self.c.clipPath(path, doAntiAlias=True)
        b = path.getBounds()
        # vertical value gradient: things get a touch darker toward their bottom
        if grad > 0:
            sh = skia.GradientShader.MakeLinear(
                [skia.Point(0, b.top()), skia.Point(0, b.bottom())],
                [C(shadow_of(base, 0.6), 0.0), C(shadow_of(base, 0.6), grad)])
            self.c.drawPath(path, skia.Paint(AntiAlias=True, Shader=sh))
        # broad volume: light falls off across the whole shape, away from the lamp
        if vol > 0:
            ax, ay = self._away(1.0)
            cx, cy = b.centerX(), b.centerY()
            r = max(b.width(), b.height()) * 0.5
            sh = skia.GradientShader.MakeLinear(
                [skia.Point(cx - ax * r, cy - ay * r * 0.6), skia.Point(cx + ax * r, cy + ay * r * 0.6)],
                [C(light_of(base, 0.5), vol * 0.35), C(base, 0.0), C(shadow_of(base, 0.7), vol)],
                [0.0, 0.45, 1.0])
            self.c.drawPath(path, skia.Paint(AntiAlias=True, Shader=sh))
        # form shadow on the side away from the light
        if shade > 0 and depth > 0:
            dx, dy = self._away(depth)
            region = diff(path, moved(path, -dx, -dy))
            self.fill(region, shadow_of(base, 0.62), alpha=shade, blur=soft)
            if core > 0:  # a tighter, darker core shadow
                dx2, dy2 = self._away(depth * 0.45)
                region2 = diff(path, moved(path, -dx2, -dy2))
                self.fill(region2, shadow_of(base, 0.8), alpha=core, blur=soft * 0.5)
        # rim highlight on the lit side
        if hl > 0 and hl_depth > 0:
            dx, dy = self._away(hl_depth)
            region = diff(path, moved(path, dx, dy))
            self.fill(region, light_of(base, 0.45), alpha=hl, blur=soft * 0.45)
        if gloss > 0:
            dx, dy = self._away(-b.width() * 0.18)
            cx, cy = b.centerX() + dx, b.centerY() + dy * 0.6
            g = skia.GradientShader.MakeRadial(skia.Point(cx, cy), max(4, b.width() * 0.32),
                                               [C(light_of(base, 0.7), gloss), C(base, 0.0)])
            self.c.drawPath(path, skia.Paint(AntiAlias=True, Shader=g))
        self.c.restore()
        if ink:
            self.stroke(path, ink_col or ink_of(base), ink_w)

    def clip_shade(self, clip, region, color, alpha=0.5, blur=4.0):
        """Paint `region` inside `clip` only (for folds, cast shadows...)."""
        self.c.save()
        self.c.clipPath(clip, doAntiAlias=True)
        self.fill(region, color, alpha=alpha, blur=blur)
        self.c.restore()

    def line(self, points, color, w0=2.5, w1=0.8, wmid=None, alpha=1.0, blur=0.0, tension=0.5):
        self.fill(taper(points, w0, w1, wmid=wmid, tension=tension), color, alpha=alpha, blur=blur)

    def glow(self, cx, cy, r, color, alpha=0.8):
        g = skia.GradientShader.MakeRadial(skia.Point(cx, cy), r, [C(color, alpha), C(color, 0.0)])
        self.c.drawCircle(cx, cy, r, skia.Paint(AntiAlias=True, Shader=g))

    def image(self) -> np.ndarray:
        img = self.surface.makeImageSnapshot()
        arr = img.toarray(colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType)
        return arr.copy()


# ----------------------------------------------------------------------------
# numpy texture passes
# ----------------------------------------------------------------------------

def noise_field(h, w, scales=((48, 0.5), (12, 0.3), (3, 0.2)), seed=0):
    from scipy.ndimage import gaussian_filter
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    for s, amp in scales:
        n = gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), s)
        n /= (n.std() + 1e-6)
        out += n * amp
    return out / (sum(a for _, a in scales))


def gouache(rgba: np.ndarray, seed=0, strength=1.0):
    """Mottled paint + paper fibre + fine print grain."""
    from scipy.ndimage import gaussian_filter
    h, w = rgba.shape[:2]
    rgb = rgba[..., :3].astype(np.float32) / 255.0
    blot = noise_field(h, w, ((26, 0.6), (8, 0.4)), seed)
    fine = noise_field(h, w, ((0.7, 1.0),), seed + 1)
    rng = np.random.default_rng(seed + 2)
    # paper fibres: stretched noise
    fib = gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), (0.6, 5.0))
    fib /= fib.std() + 1e-6
    lum = rgb.mean(axis=2, keepdims=True)
    k = strength
    rgb = rgb * (1.0 + 0.075 * k * blot[..., None])                  # value mottling
    rgb += 0.018 * k * fine[..., None]                                # print grain
    rgb += 0.012 * k * fib[..., None] * (0.4 + lum)                   # paper fibres
    # slight colour bleed: blotches push hue a bit warm / cool
    rgb[..., 0] *= 1.0 + 0.02 * k * blot
    rgb[..., 2] *= 1.0 - 0.02 * k * blot
    out = rgba.copy()
    out[..., :3] = np.clip(rgb * 255.0, 0, 255).astype(np.uint8)
    return out


def grade_art(rgba: np.ndarray, desat=0.22, foot_dark=0.22, seed=0):
    """Mute the palette and sink the lower part of the figure into shadow,
    as if lit from above by a lamp — keeps all six figures in one family."""
    from scipy.ndimage import gaussian_filter
    h, w = rgba.shape[:2]
    rgb = rgba[..., :3].astype(np.float32) / 255.0
    lum = (rgb * np.array([0.3, 0.59, 0.11], np.float32)).sum(axis=2, keepdims=True)
    rgb = rgb * (1 - desat) + lum * desat
    a = rgba[..., 3].astype(np.float32) / 255.0
    ys = np.nonzero(a.max(axis=1) > 0.5)[0]
    if len(ys):
        top, bot = ys[0], ys[-1]
        t = np.clip((np.arange(h) - (top + (bot - top) * 0.55)) / max(1, (bot - top) * 0.45), 0, 1)
        rgb *= (1 - foot_dark * t ** 1.5)[:, None, None]
    # gentle S-curve for a printed, slightly contrasty look
    rgb = np.clip(rgb, 0, 1)
    rgb = rgb + 0.10 * (rgb - 0.5) * (1 - np.abs(rgb - 0.5) * 2)
    # dry-brush streaks: directional noise that slightly lifts/lowers value
    rng = np.random.default_rng(seed + 9)
    st = gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), (1.2, 7.0))
    st = np.tanh(st / (st.std() + 1e-6) * 1.4)
    rgb *= 1.0 + 0.045 * st[..., None]
    out = rgba.copy()
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    return out
