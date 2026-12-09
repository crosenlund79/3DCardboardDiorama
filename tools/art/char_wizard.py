"""Master Orrin Vael — the Wizard. Wide-brimmed hat, gnarled staff with a crystal, flowing beard."""
from paintkit import *
from figure import *

ROBE = hx('3f4058')
ROBE_IN = hx('5b2f3a')
TRIM = hx('b08f52')
HAT = hx('39394d')
SKIN = hx('c09276')
BEARD = hx('cfc8bc')
STAFF = hx('5c4330')
CRYSTAL = hx('8fd1d6')
SASH = hx('7a3d2c')
BOOT = hx('33261e')


def staff(p, glow=True):
    st = taper([(148, 968), (156, 700), (162, 420), (170, 200), (176, 150)], 15, 12, wmid=16, n=60)
    p.shape(st, STAFF, depth=6, soft=3, hl=0.5, hl_depth=5, ink_w=2.2)
    for y in (300, 520, 760):
        p.line([(150 + (968 - y) * -0.03, y), (170 + (968 - y) * -0.03, y + 8)], shadow_of(STAFF, 0.8), 2.0, 1.0, alpha=0.7)
    # gnarled claw holding the crystal
    for pts in ([(170, 160), (150, 120), (154, 82), (170, 64)], [(178, 158), (204, 120), (200, 84), (186, 62)],
                [(174, 156), (178, 110), (176, 70)]):
        p.shape(taper(pts, 11, 4), STAFF, depth=4, hl=0.5, ink_w=1.8)
    if glow:
        p.glow(176, 98, 90, hx('7fd8e0'), 0.35)
    gem = blob([(176, 62), (196, 92), (178, 136), (158, 96)], sharp=(0, 1, 2, 3))
    p.shape(gem, CRYSTAL, depth=10, soft=4, hl=0.8, hl_depth=6, ink_w=2.0, ink_col=hx('2a4a50'))
    p.fill(poly([(176, 66), (186, 92), (176, 92)]), hx('f2fffc'), alpha=0.7)
    if glow:
        p.glow(176, 98, 26, hx('e8ffff'), 0.6)


def magic(p):
    p.glow(500, 360, 70, hx('7fd8e0'), 0.3)
    for k, (r, a0) in enumerate(((34, 0), (24, 2.2), (14, 4.1))):
        pts = [(500 + math.cos(a0 + t) * r * (1 - t / 9), 362 + math.sin(a0 + t) * r * 0.7 * (1 - t / 9))
               for t in np.linspace(0, 4.8, 14)]
        p.line(pts, hx('bff4f2'), 3.2 - k * 0.6, 0.6, alpha=0.85)
    for (x, y, r) in ((470, 330, 3), (528, 344, 2.4), (512, 312, 2.0), (486, 392, 2.2)):
        p.fill(ellipse(x, y, r, r), hx('eaffff'))


def draw_front(p: Painter):
    # boot tips under the robe
    for ax, d in ((256, -1), (350, 1)):
        f = foot_shape((ax, 944), d, length=46, height=38, width=26)
        p.shape(f, BOOT, depth=8, hl=0.3)
        sole(p, (ax, 944), d, length=46, height=38, width=26)
    # robe body (A-line)
    robe = blob([(236, 318), (366, 318), (392, 460), (420, 700), (448, 930), (380, 952), (300, 944),
                 (220, 954), (150, 936), (176, 700), (204, 460)], tension=0.5)
    p.shape(robe, ROBE, depth=26, soft=12, core=0.25)
    cloth_folds(p, robe, [[(260, 560), (238, 760), (214, 940)], [(300, 600), (298, 780), (300, 940)],
                          [(346, 560), (370, 760), (392, 940)], [(222, 640), (196, 800), (180, 930)],
                          [(380, 640), (410, 800), (426, 930)]], ROBE, w=7)
    # front opening with trim
    opening = blob([(292, 540), (312, 540), (330, 940), (270, 942)], sharp=(0, 1, 2, 3))
    p.shape(opening, ROBE_IN, depth=10, soft=5)
    p.line([(292, 540), (276, 740), (268, 942)], TRIM, 6, 6)
    p.line([(312, 540), (322, 740), (332, 940)], TRIM, 6, 6)
    # embroidered hem
    hem = curve([(152, 930), (220, 950), (300, 942), (380, 950), (448, 928)])
    p.stroke(hem, TRIM, 9)
    p.stroke(hem, shadow_of(TRIM, 0.7), 1.6)
    for k in range(10):
        x = 166 + k * 30
        p.fill(ellipse(x, 938 + (4 if 3 < k < 7 else 0), 3, 3), hx('e3d3a6'), alpha=0.9)
    # sash & hanging book
    sash = blob([(226, 520), (376, 520), (382, 552), (222, 552)], sharp=(0, 1, 2, 3))
    p.shape(sash, SASH, depth=6, hl=0.4, ink_w=2.0)
    p.shape(taper([(250, 550), (244, 610), (236, 660)], 16, 10), SASH, depth=6, ink_w=1.8)
    book = rotated(rect(330, 560, 384, 630, 4), 8, 356, 594)
    p.shape(book, hx('5a2f24'), depth=8, hl=0.45, ink_w=2.0)
    p.shape(rotated(rect(336, 566, 378, 624, 3), 8, 356, 594), hx('6b3a2c'), depth=4, hl=0.3, ink_w=1.4)
    p.shape(rotated(ellipse(357, 594, 9, 9), 0, 0, 0), TRIM, depth=3, gloss=0.5, ink_w=1.4)
    p.stroke(curve([(346, 548), (352, 566)]), hx('3a2a20'), 3)
    # torso / chest of robe
    chest = blob([(236, 318), (366, 318), (382, 420), (372, 524), (230, 524), (220, 420)], tension=0.5)
    p.shape(chest, ROBE, depth=18, soft=8)
    # ---- raised casting hand (viewer-right) with sleeve ----
    sleeve_r = blob([(358, 326), (398, 330), (450, 420), (490, 470), (464, 500), (424, 486), (380, 430)], tension=0.5)
    p.shape(sleeve_r, ROBE, depth=16, soft=8)
    cuff_r = blob([(450, 440), (494, 462), (474, 504), (430, 486)], tension=0.5)
    p.shape(cuff_r, ROBE_IN, depth=8)
    p.stroke(curve([(452, 446), (492, 466)]), TRIM, 4)
    # open palm with spread fingers
    hx_, hy = 488, 430
    palm = blob([(hx_ - 18, hy + 26), (hx_ - 20, hy - 4), (hx_ - 4, hy - 16), (hx_ + 16, hy - 8),
                 (hx_ + 18, hy + 18), (hx_ + 4, hy + 34)], tension=0.6)
    for (fx, fy, ang, ln) in ((-14, -6, -100, 30), (-3, -12, -84, 36), (8, -10, -68, 34), (16, -2, -50, 26),
                              (-18, 12, -150, 24)):
        a = math.radians(ang)
        f = limb((hx_ + fx, hy + fy), (hx_ + fx + math.cos(a) * ln, hy + fy + math.sin(a) * ln), 11, 8)
        p.shape(f, SKIN, depth=4, hl=0.3, ink_w=1.8)
    p.shape(palm, SKIN, depth=8, hl=0.35)
    magic(p)
    # ---- staff hand (viewer-left) ----
    sleeve_l = blob([(244, 326), (206, 336), (168, 440), (150, 500), (186, 516), (214, 470), (240, 400)], tension=0.5)
    staff(p)
    p.shape(sleeve_l, ROBE, depth=16, soft=8)
    cuff_l = blob([(146, 476), (196, 482), (190, 526), (140, 516)], tension=0.5)
    p.shape(cuff_l, ROBE_IN, depth=8)
    p.stroke(curve([(146, 482), (194, 488)]), TRIM, 4)
    h = fist(166, 540, 21, d=1)
    p.shape(h, SKIN, depth=8, hl=0.35)
    knuckles(p, 166, 540, 21, ink_of(SKIN))
    # ---- head, beard, hat ----
    face_3q(p, 302, 262, s=0.95, skin=SKIN, d=1, mouth=False, brow=hx('d8d0c4'), age=1.0)
    # huge white brows
    for (x0, y0, x1, y1) in ((270, 244, 306, 238), (312, 240, 340, 246)):
        p.line([(x0, y0), ((x0 + x1) / 2, y0 - 8), (x1, y1)], BEARD, 7, 2.5)
    # moustache + long beard
    beard = blob([(258, 284), (282, 296), (302, 290), (326, 296), (348, 284), (356, 326), (350, 372),
                  (338, 404), (342, 440), (322, 462), (316, 500), (300, 540), (294, 496), (276, 470),
                  (266, 430), (256, 400), (262, 366), (250, 326)], tension=0.55)
    p.shape(beard, BEARD, depth=18, soft=7, hl=0.4, core=0.3, ink_col=hx('5a544c'))
    p.c.save()
    p.c.clipPath(beard, doAntiAlias=True)
    rng = np.random.default_rng(3)
    for k in range(26):
        x0 = 262 + rng.random() * 86
        y0 = 300 + rng.random() * 60
        bend = (rng.random() - 0.5) * 30
        x1 = 300 + (x0 - 300) * 0.35 + bend * 0.3
        y1 = y0 + 120 + rng.random() * 120
        col = shadow_of(BEARD, 0.6) if k % 2 else light_of(BEARD, 0.5)
        p.line([(x0, y0), ((x0 + x1) / 2 + bend, (y0 + y1) / 2), (x1, y1)], col, 2.2, 0.5, alpha=0.55)
    p.c.restore()
    mous = blob([(300, 288), (330, 286), (352, 306), (330, 304), (302, 300), (274, 308), (256, 300),
                 (276, 286)], tension=0.6)
    p.shape(mous, light_of(BEARD, 0.2), depth=6, hl=0.4, ink_w=1.6, ink_col=hx('6a645c'))
    # side hair
    for side in (-1, 1):
        x = 300 + side * 48
        hair = blob([(x - 10, 238), (x + 10, 236), (x + side * 16, 300), (x + side * 4, 330), (x - side * 8, 290)])
        p.shape(hair, BEARD, depth=8, ink_col=hx('6a645c'))
    # hat: brim + cone with a crooked tip
    cone = blob([(244, 210), (272, 140), (300, 90), (330, 54), (372, 30), (420, 44), (398, 56), (366, 76),
                 (350, 130), (362, 210)], sharp=(5,), tension=0.5)
    p.shape(cone, HAT, depth=22, soft=10, core=0.3, hl=0.4)
    band = blob([(248, 186), (360, 186), (362, 212), (244, 212)], sharp=(0, 1, 2, 3))
    p.shape(band, SASH, depth=5, hl=0.4, ink_w=1.8)
    p.shape(ellipse(334, 198, 9, 9), TRIM, depth=3, gloss=0.6, ink_w=1.4)
    brim = blob([(176, 222), (240, 200), (300, 196), (372, 200), (430, 216), (410, 232), (300, 238),
                 (196, 236)], tension=0.55)
    p.shape(brim, HAT, depth=10, soft=5, hl=0.45)
    # brim shadow on the face
    p.c.save()
    p.c.clipPath(union(ellipse(302, 262, 48, 58), beard), doAntiAlias=True)
    p.fill(ellipse(300, 236, 70, 22), hx('17141c'), alpha=0.6, blur=8)
    p.c.restore()
    # stitched patch on the hat
    p.shape(rotated(rect(290, 120, 312, 142), 12, 300, 130), hx('4c3f4c'), depth=3, ink_w=1.4)


def draw_back(p: Painter):
    for ax, d in ((256, -1), (350, 1)):
        p.shape(foot_shape((ax, 944), d, length=46, height=38, width=26), BOOT, depth=8)
    staff(p, glow=False)
    sleeve_r = blob([(358, 326), (398, 330), (450, 420), (490, 470), (464, 500), (424, 486), (380, 430)], tension=0.5)
    p.shape(sleeve_r, ROBE, depth=16, soft=8)
    p.shape(blob([(470, 420), (500, 410), (510, 450), (480, 460)]), SKIN, depth=6)
    magic(p)
    robe = blob([(236, 300), (366, 300), (392, 460), (420, 700), (448, 930), (380, 952), (300, 944),
                 (220, 954), (150, 936), (176, 700), (204, 460)], tension=0.5)
    p.shape(robe, ROBE, depth=26, soft=12, core=0.25)
    cloth_folds(p, robe, [[(260, 420), (238, 760), (214, 940)], [(300, 440), (298, 780), (300, 940)],
                          [(346, 420), (370, 760), (392, 940)]], ROBE, w=8)
    hem = curve([(152, 930), (220, 950), (300, 942), (380, 950), (448, 928)])
    p.stroke(hem, TRIM, 9)
    sash = blob([(226, 520), (376, 520), (382, 552), (222, 552)], sharp=(0, 1, 2, 3))
    p.shape(sash, SASH, depth=6, hl=0.4, ink_w=2.0)
    p.shape(blob([(244, 326), (206, 336), (168, 440), (150, 500), (186, 516), (214, 470), (240, 400)]), ROBE, depth=16)
    p.shape(fist(166, 540, 21, d=1), SKIN, depth=8)
    # hair falling down the back
    hair = blob([(250, 226), (350, 226), (360, 300), (344, 340), (322, 352), (300, 370), (280, 350),
                 (256, 340), (240, 300)], tension=0.55)
    p.shape(hair, hx('a8a298'), depth=16, core=0.3, ink_col=hx('5a544c'))
    p.c.save()
    p.c.clipPath(hair, doAntiAlias=True)
    for k in range(16):
        x0 = 252 + k * 6.5
        p.line([(x0, 230), (x0 + (x0 - 300) * 0.1, 300), (300 + (x0 - 300) * 0.5, 370)],
               shadow_of(BEARD, 0.7) if k % 2 else light_of(BEARD, 0.3), 2.0, 0.6, alpha=0.6)
    p.c.restore()
    cone = blob([(244, 210), (272, 140), (300, 90), (330, 54), (372, 30), (420, 44), (398, 56), (366, 76),
                 (350, 130), (362, 210)], sharp=(5,), tension=0.5)
    p.shape(cone, HAT, depth=22, soft=10, core=0.3, hl=0.4)
    band = blob([(248, 186), (360, 186), (362, 212), (244, 212)], sharp=(0, 1, 2, 3))
    p.shape(band, SASH, depth=5, hl=0.4, ink_w=1.8)
    brim = blob([(176, 222), (240, 200), (300, 196), (372, 200), (430, 216), (410, 232), (300, 238),
                 (196, 236)], tension=0.55)
    p.shape(brim, HAT, depth=10, soft=5, hl=0.45)


CHARACTER = {
    'id': 'wizard',
    'name': 'Orrin Vael',
    'title': 'Archivist of the Hollow Tower',
    'front': draw_front,
    'back': draw_back,
    'portrait': (205, 150, 405, 400),
    'team': 'hero',
    'ranged': True,
}
