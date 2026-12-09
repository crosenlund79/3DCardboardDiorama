"""Sir Aldric — the Knight. Kite shield, raised longsword, crimson tabard."""
from paintkit import *
from figure import *

STEEL = hx('8d9298')
STEEL_D = hx('5d6268')
MAIL = hx('6b6e70')
TABARD = hx('6e2a28')
TABARD_TRIM = hx('c9a95c')
CAPE = hx('2b3444')
CAPE_IN = hx('5a2324')
LEATHER = hx('5b3d2b')
GOLD = hx('b8944c')
SHIELD_FIELD = hx('2e3d50')
CREAMY = hx('d8ccb0')


def mail_pattern(p: Painter, clip, x0, y0, x1, y1, col, step=9):
    p.c.save()
    p.c.clipPath(clip, doAntiAlias=True)
    for j, y in enumerate(range(int(y0), int(y1), step - 2)):
        off = (j % 2) * step / 2
        x = x0 - step + off
        while x < x1 + step:
            arc = skia.Path()
            arc.addArc(skia.Rect.MakeXYWH(x, y, step, step - 2), 10, 160)
            p.stroke(arc, col, 1.4, alpha=0.55)
            x += step
    p.c.restore()


def rivets(p, pts, r=3.2):
    for x, y in pts:
        p.fill(ellipse(x, y, r, r), STEEL_D)
        p.fill(ellipse(x - 0.8, y - 0.9, r * 0.45, r * 0.45), light_of(STEEL, 0.6))


def leg(p, hip, knee, ankle, foot_dir, front=True):
    # mail chausses on the thigh
    thigh = limb(hip, knee, 76, 56, bulge=0.1)
    p.shape(thigh, MAIL, depth=20)
    mail_pattern(p, thigh, hip[0] - 50, hip[1] - 10, hip[0] + 50, knee[1], shadow_of(MAIL, 0.6))
    # greave, flaring slightly at the calf
    shin = taper([(knee[0], knee[1] + 6), ((knee[0] + ankle[0]) / 2 + foot_dir * 3, (knee[1] + ankle[1]) / 2),
                  ankle], 52, 40, wmid=58, n=30)
    p.shape(shin, STEEL, depth=16, gloss=0.35, core=0.25)
    p.line([(knee[0] - foot_dir * 6, knee[1] + 34), (ankle[0] - foot_dir * 6, ankle[1] - 26)],
           light_of(STEEL, 0.6), 3.2, 1.0, alpha=0.75)
    # poleyn (knee cop) with a side wing
    kx, ky = knee
    poleyn = blob([(kx - 28, ky - 14), (kx, ky - 30), (kx + 28, ky - 14), (kx + 30, ky + 14), (kx, ky + 34),
                   (kx - 30, ky + 14)], tension=0.55)
    wing = blob([(kx - foot_dir * 8, ky - 6), (kx - foot_dir * 44, ky - 18), (kx - foot_dir * 40, ky + 20),
                 (kx - foot_dir * 8, ky + 16)], tension=0.5)
    p.shape(wing, STEEL_D, depth=8, gloss=0.3)
    p.shape(poleyn, STEEL, depth=12, gloss=0.55, hl=0.5)
    p.line([(kx, ky - 26), (kx, ky + 28)], light_of(STEEL, 0.5), 2.4, 1.0, alpha=0.6)
    rivets(p, [(kx - foot_dir * 30, ky + 2)])
    # sabaton
    f = foot_shape((ankle[0], ankle[1] + 4), foot_dir, length=56, height=44, width=30, pointed=True)
    p.shape(f, STEEL_D, depth=10, gloss=0.35, hl=0.45)
    ax, ay = ankle
    for k in range(3):
        y = ay - 6 + k * 12
        p.line([(ax - foot_dir * 26, y + 4), (ax + foot_dir * (18 + k * 9), y)], ink_of(STEEL), 1.8, 1.1, alpha=0.6)
    sole(p, (ankle[0], ankle[1] + 4), foot_dir, length=60, height=44, width=30)


def draw_front(p: Painter):
    # ---------------- cape (behind) ----------------
    cape = blob([(222, 300), (378, 300), (430, 420), (470, 640), (492, 860), (440, 888), (380, 870),
                 (300, 880), (220, 872), (150, 890), (104, 862), (130, 640), (168, 420)], tension=0.55)
    p.shape(cape, CAPE, depth=26, soft=12, shade=0.6, hl=0.2)
    # inner lining visible at the swept-back right edge
    lining = blob([(452, 560), (480, 700), (494, 858), (452, 884), (466, 720)], tension=0.6)
    p.shape(lining, CAPE_IN, depth=8, hl=0.15, ink_w=2.0)
    for x0, x1 in ((180, 150), (420, 455), (250, 230)):
        p.line([(x0, 600), (x0 + (x1 - x0) * 0.5, 740), (x1, 870)], shadow_of(CAPE, 0.8), 5, 1.5, alpha=0.5, blur=2)

    # ---------------- legs ----------------
    leg(p, (258, 600), (232, 786), (214, 940), -1)
    leg(p, (342, 600), (372, 782), (396, 936), +1)

    # ---------------- torso ----------------
    torso = blob([(218, 320), (382, 320), (398, 400), (380, 520), (372, 610), (228, 610), (220, 520),
                  (202, 400)], tension=0.5)
    p.shape(torso, MAIL, depth=20)
    mail_pattern(p, torso, 200, 310, 400, 620, shadow_of(MAIL, 0.65))
    # tabard: chest panel + split skirt
    tab = blob([(240, 330), (360, 330), (372, 460), (366, 560), (382, 720), (330, 726), (302, 650),
                (272, 726), (220, 720), (236, 560), (230, 460)], sharp=(5, 6, 7, 8), tension=0.45)
    p.shape(tab, TABARD, depth=22, soft=9, shade=0.6, hl=0.3, core=0.25)
    # trim along tabard edges
    p.stroke(curve([(220, 720), (272, 726)]), TABARD_TRIM, 5)
    p.stroke(curve([(330, 726), (382, 720)]), TABARD_TRIM, 5)
    # heraldic device: a pale gold tower
    tower = union(rect(282, 405, 318, 470),
                  rect(276, 392, 286, 410), rect(295, 392, 305, 410), rect(314, 392, 324, 410),
                  rect(276, 402, 324, 412))
    tower = diff(tower, rect(295, 448, 305, 471, 4))
    p.shape(tower, GOLD, depth=5, soft=2, hl=0.5, hl_depth=3, ink_w=1.6)
    # fabric folds in skirt
    for pts in ([(262, 600), (256, 660), (246, 716)], [(348, 600), (352, 660), (360, 716)],
                [(300, 560), (302, 600), (302, 648)]):
        p.line(pts, shadow_of(TABARD, 0.85), 4.5, 1.0, alpha=0.6, blur=1.5)
    # belt
    belt = blob([(226, 522), (376, 522), (380, 548), (222, 548)], sharp=(0, 1, 2, 3))
    p.shape(belt, LEATHER, depth=6, hl=0.4, ink_w=2.0)
    p.shape(rect(286, 518, 314, 552, 4), GOLD, depth=4, hl=0.6, ink_w=1.8, gloss=0.4)
    p.stroke(rect(293, 526, 307, 544, 2), shadow_of(GOLD, 0.7), 2)
    # gorget
    gorget = blob([(248, 300), (352, 300), (368, 336), (300, 352), (232, 336)], tension=0.5)
    p.shape(gorget, STEEL, depth=9, gloss=0.4)

    # ---------------- sword arm (viewer right) ----------------
    upper = limb((382, 336), (432, 452), 62, 50, bulge=0.1)
    p.shape(upper, STEEL, depth=14, gloss=0.3)
    fore = limb((432, 452), (454, 540), 52, 44, bulge=0.12)
    p.shape(fore, STEEL, depth=12, gloss=0.3)
    p.shape(ellipse(434, 454, 24, 20), STEEL, depth=7, hl=0.5, gloss=0.5)   # couter
    # pauldron right
    pr = blob([(352, 306), (404, 300), (436, 336), (430, 384), (392, 380), (360, 352)], tension=0.55)
    p.shape(pr, STEEL, depth=14, gloss=0.5, hl=0.5)
    for k in range(2):
        p.stroke(curve([(370 + k * 6, 352 + k * 14), (402, 366 + k * 12), (430, 380 + k * 8)]),
                 ink_of(STEEL), 1.8)
    rivets(p, [(394, 318), (420, 336)])

    # ---------------- sword ----------------
    gx, gy = 462, 548
    tip = (548, 118)
    dx, dy = tip[0] - gx, tip[1] - gy
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    bw = 13
    blade = poly([(gx + nx * bw, gy + ny * bw), (tip[0] - ux * 40 + nx * bw * 0.8, tip[1] - uy * 40 + ny * bw * 0.8),
                  tip, (tip[0] - ux * 40 - nx * bw * 0.8, tip[1] - uy * 40 - ny * bw * 0.8),
                  (gx - nx * bw, gy - ny * bw)])
    p.shape(blade, hx('a7adb2'), depth=6, soft=3, hl=0.7, hl_depth=6, gloss=0.2, ink_w=2.2)
    # fuller (groove) + edge glint
    p.line([(gx + ux * 20, gy + uy * 20), (tip[0] - ux * 90, tip[1] - uy * 90)], hx('6e757c'), 4, 2)
    p.line([(gx + ux * 30 - nx * 9, gy + uy * 30 - ny * 9), (tip[0] - ux * 50 - nx * 6, tip[1] - uy * 50 - ny * 6)],
           hx('eef0ec'), 2.0, 0.6, alpha=0.8)
    # crossguard
    cg = taper([(gx - nx * 44, gy - ny * 44), (gx, gy), (gx + nx * 44, gy + ny * 44)], 9, 9, wmid=13)
    p.shape(cg, GOLD, depth=5, soft=2, hl=0.6, gloss=0.4, ink_w=2.0)
    # grip + pommel (below hand)
    grip = limb((gx, gy), (gx - ux * 74, gy - uy * 74), 13, 12)
    p.shape(grip, LEATHER, depth=4, hl=0.4, ink_w=2.0)
    p.shape(ellipse(gx - ux * 82, gy - uy * 82, 13, 13), GOLD, depth=5, gloss=0.6, ink_w=2.0)
    # gauntlet gripping
    cuff = blob([(430, 512), (474, 506), (480, 540), (436, 548)], tension=0.5)
    p.shape(cuff, STEEL, depth=8, gloss=0.5, hl=0.5)
    hand = fist(462, 560, 24, d=1)
    p.shape(hand, STEEL_D, depth=9, gloss=0.45, hl=0.5)
    knuckles(p, 462, 560, 24, ink_of(STEEL))

    # ---------------- helmet ----------------
    helm = blob([(252, 170), (300, 146), (348, 170), (362, 226), (356, 290), (300, 304), (244, 290),
                 (238, 226)], tension=0.55)
    p.shape(helm, STEEL, depth=18, gloss=0.55, hl=0.5, core=0.2)
    # visor plate
    visor = blob([(254, 214), (346, 214), (352, 252), (330, 290), (300, 298), (270, 290), (248, 252)], tension=0.5)
    p.shape(visor, hx('7f858b'), depth=10, gloss=0.35, hl=0.45, ink_w=2.0)
    # eye slit with a faint glint
    slit = blob([(258, 228), (342, 228), (338, 241), (262, 241)], sharp=(0, 1, 2, 3))
    p.fill(slit, hx('120e10'))
    p.fill(ellipse(282, 234, 5, 2.4), hx('6d5a3a'), alpha=0.8)
    p.fill(ellipse(318, 234, 5, 2.4), hx('6d5a3a'), alpha=0.8)
    # ridge + breaths
    p.line([(300, 150), (300, 222)], light_of(STEEL, 0.5), 4, 2, alpha=0.8)
    p.line([(302, 154), (303, 220)], ink_of(STEEL), 1.6, 1.0, alpha=0.6)
    for k in range(4):
        for side in (-1, 1):
            x = 300 + side * (16 + k * 9)
            p.fill(ellipse(x, 262 + k * 3, 2.6, 2.6), hx('1b1618'))
    p.line([(300, 244), (300, 294)], light_of(STEEL, 0.4), 3, 1.5, alpha=0.6)
    # brass circlet band
    band = taper([(244, 200), (300, 190), (356, 200)], 8, 8, wmid=9, cap=False)
    p.shape(band, GOLD, depth=3, soft=2, hl=0.6, ink_w=1.6)
    # ---------------- plume ----------------
    plume = blob([(296, 150), (286, 108), (250, 72), (196, 66), (150, 88), (126, 130), (140, 140),
                  (168, 112), (210, 104), (248, 122), (270, 154)], tension=0.6)
    p.shape(plume, hx('9a2e2a'), depth=14, soft=6, hl=0.45, core=0.2)
    for k in range(6):
        t = k / 5
        x0 = 280 - t * 120
        p.line([(x0 + 10, 140 - t * 20), (x0 - 10, 100 - t * 10), (x0 - 34, 96 + t * 10)],
               shadow_of(hx('9a2e2a'), 0.85), 2.2, 0.6, alpha=0.65)
    p.line([(276, 120), (230, 92), (180, 84)], light_of(hx('9a2e2a'), 0.6), 3, 0.8, alpha=0.6)
    # plume holder
    p.shape(rect(288, 138, 310, 158, 5), GOLD, depth=3, hl=0.6, ink_w=1.6)

    # ---------------- shield arm & kite shield (viewer left) ----------------
    upper_l = limb((216, 336), (176, 446), 58, 46, bulge=0.1)
    p.shape(upper_l, STEEL, depth=14, gloss=0.3)
    pl = blob([(248, 306), (196, 300), (164, 336), (170, 384), (208, 380), (240, 352)], tension=0.55)
    p.shape(pl, STEEL, depth=14, gloss=0.5, hl=0.5)
    rivets(p, [(206, 318), (180, 336)])
    shield = blob([(96, 382), (172, 352), (258, 378), (262, 470), (240, 590), (186, 724), (130, 610),
                   (98, 480)], sharp=(0, 2, 5), tension=0.5)
    shield = rotated(shield, -6, 180, 520)
    p.shape(shield, SHIELD_FIELD, depth=20, soft=10, shade=0.65, hl=0.4, gloss=0.25, core=0.2, ink_w=3.0)
    # bordure
    inner = rotated(blob([(110, 392), (172, 368), (246, 390), (248, 470), (228, 584), (186, 696), (142, 604),
                          (112, 482)], sharp=(0, 2, 5), tension=0.5), -6, 180, 520)
    p.c.save()
    p.c.clipPath(shield, doAntiAlias=True)
    p.fill(diff(shield, inner), CREAMY)
    p.c.restore()
    p.stroke(inner, ink_of(SHIELD_FIELD), 2.0)
    # chevron
    chev = rotated(poly([(106, 548), (180, 456), (254, 548), (254, 584), (180, 494), (106, 584)]), -6, 180, 520)
    p.c.save()
    p.c.clipPath(inner, doAntiAlias=True)
    p.shape(chev, GOLD, depth=6, soft=3, hl=0.5, ink_w=1.8)
    # three small stars (mullets)
    for (sx, sy, r) in ((146, 430, 13), (214, 430, 13), (180, 610, 15)):
        star = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            rr = r if k % 2 == 0 else r * 0.45
            star.append((sx + math.cos(a) * rr, sy + math.sin(a) * rr))
        p.shape(rotated(poly(star), -6, 180, 520), CREAMY, depth=3, soft=2, hl=0.4, ink_w=1.4)
    # shield wear: a couple of scratches
    for pts in ([(130, 470), (152, 486)], [(200, 640), (214, 628)], [(222, 404), (240, 420)]):
        p.line(pts, light_of(SHIELD_FIELD, 0.5), 1.8, 0.4, alpha=0.6)
    p.c.restore()
    # boss rivets on bordure
    rivets(p, [(116, 398), (244, 404), (250, 520), (108, 512), (188, 676)], r=3.6)


def draw_back(p: Painter):
    """Rear view, drawn with front-view coordinates on a mirrored canvas."""
    # legs (back of greaves) — drawn first, cape covers the thighs
    leg(p, (258, 600), (232, 786), (214, 940), -1, front=False)
    leg(p, (342, 600), (372, 782), (396, 936), +1, front=False)
    # sword blade still visible behind the shoulder
    gx, gy = 462, 548
    tip = (548, 118)
    dx, dy = tip[0] - gx, tip[1] - gy
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    bw = 13
    blade = poly([(gx + nx * bw, gy + ny * bw), (tip[0] - ux * 40 + nx * bw * 0.8, tip[1] - uy * 40 + ny * bw * 0.8),
                  tip, (tip[0] - ux * 40 - nx * bw * 0.8, tip[1] - uy * 40 - ny * bw * 0.8),
                  (gx - nx * bw, gy - ny * bw)])
    p.shape(blade, hx('9aa0a6'), depth=6, soft=3, hl=0.6, ink_w=2.2)
    cg = taper([(gx - nx * 44, gy - ny * 44), (gx, gy), (gx + nx * 44, gy + ny * 44)], 9, 9, wmid=13)
    p.shape(cg, GOLD, depth=5, soft=2, hl=0.5, ink_w=2.0)
    grip = limb((gx, gy), (gx - ux * 74, gy - uy * 74), 13, 12)
    p.shape(grip, LEATHER, depth=4, ink_w=2.0)
    p.shape(ellipse(gx - ux * 82, gy - uy * 82, 13, 13), GOLD, depth=5, ink_w=2.0)
    # arms
    p.shape(limb((382, 336), (432, 452), 58, 46), STEEL, depth=14)
    p.shape(limb((432, 452), (452, 552), 46, 40), STEEL, depth=12)
    p.shape(blob([(440, 538), (476, 532), (488, 566), (470, 584), (442, 578)]), STEEL_D, depth=8)
    p.shape(limb((216, 336), (176, 446), 58, 46), STEEL, depth=14)
    # shield back: wooden planks + leather straps
    shield = rotated(blob([(96, 382), (172, 352), (258, 378), (262, 470), (240, 590), (186, 724), (130, 610),
                           (98, 480)], sharp=(0, 2, 5), tension=0.5), -6, 180, 520)
    wood = hx('6d4f36')
    p.shape(shield, wood, depth=18, soft=9, hl=0.3, ink_w=3.0)
    p.c.save()
    p.c.clipPath(shield, doAntiAlias=True)
    for k in range(7):
        x = 100 + k * 26
        p.line([(x, 340), (x - 14, 740)], shadow_of(wood, 0.8), 2.2, 2.2, alpha=0.7)
        p.line([(x + 9, 360), (x - 4, 700)], light_of(wood, 0.3), 1.2, 0.6, alpha=0.35)
    p.c.restore()
    p.stroke(shield, hx('5d6268'), 7)
    p.stroke(shield, ink_of(wood), 2.0)
    for y in (450, 560):
        strap = rotated(rect(110, y, 252, y + 22, 4), -6, 180, 520)
        p.shape(strap, LEATHER, depth=6, hl=0.3, ink_w=1.8)
        rivets(p, [(124, y + 11 - (124 - 180) * 0.1), (238, y + 11 - (238 - 180) * 0.1)])
    # big cape covering back
    cape = blob([(214, 296), (386, 296), (440, 420), (476, 640), (496, 866), (440, 890), (380, 872),
                 (300, 884), (220, 874), (150, 892), (100, 866), (124, 640), (160, 420)], tension=0.55)
    p.shape(cape, CAPE, depth=26, soft=12, shade=0.55, hl=0.25)
    for x0, x1 in ((240, 210), (300, 300), (360, 392), (190, 140), (410, 456)):
        p.line([(x0, 360), (x0 + (x1 - x0) * 0.5, 620), (x1, 870)], shadow_of(CAPE, 0.85), 7, 2, alpha=0.55, blur=2.5)
        p.line([(x0 + 14, 380), (x0 + 14 + (x1 - x0) * 0.5, 620), (x1 + 16, 860)], light_of(CAPE, 0.4), 3, 1, alpha=0.3, blur=2)
    # pauldrons over the cape
    for pts in ([(352, 306), (404, 300), (436, 336), (430, 384), (392, 380), (360, 352)],
                [(248, 306), (196, 300), (164, 336), (170, 384), (208, 380), (240, 352)]):
        p.shape(blob(pts), STEEL, depth=14, gloss=0.4, hl=0.45)
    # helm back
    helm = blob([(252, 170), (300, 146), (348, 170), (362, 226), (356, 290), (300, 304), (244, 290),
                 (238, 226)], tension=0.55)
    p.shape(helm, STEEL, depth=18, gloss=0.5, hl=0.5, core=0.2)
    p.line([(300, 150), (300, 296)], light_of(STEEL, 0.4), 4, 2, alpha=0.7)
    band = taper([(244, 200), (300, 190), (356, 200)], 8, 8, wmid=9, cap=False)
    p.shape(band, GOLD, depth=3, soft=2, hl=0.6, ink_w=1.6)
    plume = blob([(296, 150), (286, 108), (250, 72), (196, 66), (150, 88), (126, 130), (140, 140),
                  (168, 112), (210, 104), (248, 122), (270, 154)], tension=0.6)
    p.shape(plume, hx('8a2a27'), depth=14, soft=6, hl=0.4, core=0.2)
    p.shape(rect(288, 138, 310, 158, 5), GOLD, depth=3, hl=0.6, ink_w=1.6)


CHARACTER = {
    'id': 'knight',
    'name': 'Sir Aldric',
    'title': 'Knight of the Ember Gate',
    'front': draw_front,
    'back': draw_back,
    'portrait': (215, 60, 385, 330),
    'team': 'hero',
    'ranged': False,
}
