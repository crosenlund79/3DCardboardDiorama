"""The Hollow Sentinel — an undead skeleton warrior in a rusted sallet, with a notched blade."""
from paintkit import *
from figure import *

BONE = hx('c9bea2')
BONE_D = hx('8e826a')
RUST = hx('6e5440')
IRON = hx('62615e')
CLOTH = hx('3c3a44')
CLOTH2 = hx('4e3a34')
GLOW = hx('8ff0d0')
CAVITY = hx('1a1618')


def bone(p, a, b, w=16, knob=1.5):
    p.shape(limb(a, b, w * 0.9, w * 0.8, bulge=-0.25), BONE, depth=6, soft=3, hl=0.4, ink_w=2.0)
    for (x, y) in (a, b):
        p.shape(ellipse(x, y, w * 0.55 * knob, w * 0.45 * knob), BONE, depth=4, soft=2, hl=0.4, ink_w=1.8)


def sword(p):
    g = (448, 600)
    tip = (520, 930)
    dx, dy = tip[0] - g[0], tip[1] - g[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    w = 15
    pts = [(g[0] + nx * w, g[1] + ny * w)]
    # notched edge
    for k in range(1, 9):
        t = k / 9
        off = w * (1 - t * 0.35) * (0.72 if k in (3, 6) else 1.0)
        pts.append((g[0] + ux * L * t * 0.92 + nx * off, g[1] + uy * L * t * 0.92 + ny * off))
    pts.append(tip)
    pts.append((g[0] + ux * L * 0.9 - nx * w * 0.6, g[1] + uy * L * 0.9 - ny * w * 0.6))
    pts.append((g[0] - nx * w, g[1] - ny * w))
    blade = poly(pts)
    p.shape(blade, hx('8c8a84'), depth=6, soft=3, hl=0.5, ink_w=2.0)
    p.c.save()
    p.c.clipPath(blade, doAntiAlias=True)
    for (t, r) in ((0.2, 12), (0.5, 9), (0.75, 14)):
        p.fill(ellipse(g[0] + ux * L * t, g[1] + uy * L * t, r, r * 1.4), RUST, alpha=0.6, blur=4)
    p.c.restore()
    cg = taper([(g[0] - nx * 34, g[1] - ny * 34), (g[0] + nx * 34, g[1] + ny * 34)], 10, 10)
    p.shape(cg, IRON, depth=4, hl=0.4, ink_w=1.8)
    p.shape(limb(g, (g[0] - ux * 60, g[1] - uy * 60), 13, 12), hx('3e3028'), depth=3, ink_w=1.8)
    p.shape(ellipse(g[0] - ux * 68, g[1] - uy * 68, 11, 11), IRON, depth=4, gloss=0.4, ink_w=1.6)


def shield(p, front=True):
    sh = ellipse(176, 520, 92, 98)
    # broken chunk
    broken = poly([(176, 410), (260, 420), (290, 470), (230, 470), (210, 445)])
    sh = diff(sh, broken)
    p.shape(sh, hx('4a4c48') if front else hx('5a4430'), depth=18, soft=8, hl=0.3, core=0.25, ink_w=2.6)
    p.c.save()
    p.c.clipPath(sh, doAntiAlias=True)
    if front:
        # faded painted device: a pale crescent
        cres = diff(ellipse(176, 520, 46, 46), ellipse(196, 508, 40, 40))
        p.fill(cres, hx('8a8572'), alpha=0.75)
        for (x, y, r) in ((120, 470, 20), (230, 590, 26), (150, 600, 14)):
            p.fill(ellipse(x, y, r, r), RUST, alpha=0.5, blur=6)
    else:
        for k in range(6):
            p.line([(100 + k * 30, 420), (96 + k * 30, 620)], shadow_of(hx('5a4430'), 0.8), 2, 2, alpha=0.7)
    p.c.restore()
    p.stroke(sh, IRON, 7)
    p.stroke(sh, ink_of(IRON), 1.8)
    if front:
        p.shape(ellipse(176, 520, 20, 20), IRON, depth=6, gloss=0.4, hl=0.4)
    # crack
    p.line([(232, 470), (210, 500), (220, 530), (200, 560)], CAVITY, 3, 1, alpha=0.9)


def legs(p):
    # pelvis
    pelvis = blob([(260, 590), (300, 576), (342, 590), (350, 626), (320, 640), (300, 628), (280, 640), (252, 626)],
                  tension=0.5)
    p.shape(pelvis, BONE, depth=8, hl=0.35)
    for hip, knee, ankle in (((276, 628), (252, 780), (240, 922)), ((326, 628), (356, 778), (372, 918))):
        bone(p, hip, knee, 20)
        bone(p, knee, ankle, 17)
        # second, thinner shin bone
        p.line([(knee[0] + 8, knee[1] + 14), (ankle[0] + 8, ankle[1] - 10)], BONE_D, 5, 4)
    # rusted greave on one leg
    gr = taper([(360, 800), (366, 860), (372, 900)], 44, 38)
    p.shape(gr, RUST, depth=8, hl=0.3, ink_w=2.0)
    p.fill(ellipse(362, 840, 6, 10), IRON, alpha=0.5, blur=2)
    # bony feet
    for ax, ay, d in ((240, 922, -1), (372, 918, 1)):
        p.shape(blob([(ax - 14, ay - 8), (ax + 14, ay - 10), (ax + d * 44, ay + 22), (ax + d * 46, ay + 32),
                      (ax - d * 20, ay + 32)], tension=0.5), BONE, depth=5, hl=0.3, ink_w=1.8)
        for k in range(3):
            p.line([(ax + d * (14 + k * 8), ay + 12), (ax + d * (30 + k * 8), ay + 30)], BONE_D, 2, 1)


def draw_front(p: Painter):
    # tattered cloak hanging behind
    cloak = blob([(232, 336), (372, 336), (404, 480), (424, 700), (390, 760), (372, 700), (350, 780),
                  (318, 716), (280, 800), (254, 720), (216, 770), (190, 690), (196, 480)],
                 sharp=(4, 5, 6, 7, 8, 9, 10, 11), tension=0.5)
    p.shape(cloak, CLOTH, depth=20, soft=10, core=0.25)
    legs(p)
    # spine
    for k in range(9):
        y = 460 + k * 15
        p.shape(ellipse(300, y, 9, 7), BONE_D, depth=3, hl=0.3, ink_w=1.4)
    # ribcage: dark cavity then ribs
    cav = blob([(250, 366), (350, 366), (366, 430), (350, 490), (300, 506), (250, 490), (234, 430)], tension=0.55)
    p.fill(cav, CAVITY, alpha=0.92)
    p.glow(300, 440, 60, GLOW, 0.16)
    for k in range(5):
        y = 382 + k * 22
        w = 62 - abs(k - 1.5) * 6
        for side in (-1, 1):
            rib = taper([(300 + side * 6, y), (300 + side * w * 0.8, y + 4), (300 + side * w, y + 22),
                         (300 + side * w * 0.7, y + 32)], 9, 4)
            p.shape(rib, BONE, depth=4, soft=2, hl=0.35, ink_w=1.6)
    p.shape(taper([(300, 366), (300, 470)], 14, 8), BONE, depth=4, hl=0.4, ink_w=1.6)   # sternum
    # tattered tabard/loincloth from the belt
    tab = blob([(256, 540), (346, 540), (356, 640), (344, 700), (326, 660), (310, 724), (292, 670),
                (272, 716), (258, 640)], sharp=(3, 4, 5, 6, 7), tension=0.45)
    p.shape(tab, CLOTH2, depth=12, hl=0.3, core=0.2)
    belt = blob([(250, 540), (352, 540), (354, 562), (248, 562)], sharp=(0, 1, 2, 3))
    p.shape(belt, hx('3a2c24'), depth=4, ink_w=1.8)
    p.shape(rect(290, 536, 312, 566, 3), RUST, depth=3, ink_w=1.6)
    # collarbones & shoulder blades
    for side in (-1, 1):
        p.shape(taper([(300, 358), (300 + side * 40, 350), (300 + side * 74, 362)], 10, 9), BONE, depth=4, ink_w=1.8)
    # rusted pauldron (left only)
    pa = blob([(196, 352), (236, 330), (272, 346), (270, 372), (236, 366), (204, 384)], sharp=(3, 5), tension=0.5)
    pa2 = blob([(190, 372), (232, 362), (266, 374), (262, 398), (230, 392), (196, 406)], sharp=(3, 5), tension=0.5)
    # shield arm (viewer-left)
    bone(p, (226, 368), (190, 470), 16)
    bone(p, (190, 470), (186, 530), 14)
    shield(p)
    p.shape(pa2, RUST, depth=6, hl=0.35, gloss=0.2)
    p.shape(pa, IRON, depth=6, hl=0.4, gloss=0.2)
    p.fill(ellipse(226, 350, 9, 6), RUST, alpha=0.6, blur=2)
    # sword arm (viewer-right)
    bone(p, (374, 368), (418, 470), 16)
    bone(p, (418, 470), (446, 572), 14)
    sword(p)
    hand = blob([(430, 576), (462, 570), (472, 600), (452, 618), (432, 606)], tension=0.5)
    p.shape(hand, BONE, depth=5, hl=0.3, ink_w=1.8)
    for k in range(3):
        p.line([(434, 584 + k * 9), (466, 582 + k * 10)], BONE_D, 2.4, 1.4)
    # skull
    skull = blob([(258, 236), (300, 210), (344, 230), (356, 280), (340, 320), (322, 330), (318, 352),
                  (282, 352), (278, 330), (260, 318), (246, 280)], tension=0.55)
    p.shape(skull, BONE, depth=16, core=0.25, hl=0.4)
    # sockets with glowing eyes
    for (x, y, rx) in ((280, 286, 16), (324, 284, 14)):
        p.fill(ellipse(x, y, rx, rx * 0.9), CAVITY)
        p.glow(x, y, 26, GLOW, 0.55)
        p.fill(ellipse(x, y + 1, 4.5, 3.5), hx('e8fff4'))
    p.fill(poly([(296, 302), (308, 302), (302, 318)]), CAVITY)    # nasal cavity
    # jaw + teeth
    jaw = blob([(272, 326), (330, 324), (326, 352), (300, 362), (276, 352)], tension=0.5)
    p.shape(jaw, BONE_D, depth=5, ink_w=1.6)
    for k in range(6):
        x = 280 + k * 8
        p.fill(rect(x, 324, x + 6, 338, 1.5), hx('d8ceb4'))
        p.stroke(rect(x, 324, x + 6, 338, 1.5), CAVITY, 1)
    # rusted sallet helmet
    helm = blob([(240, 262), (250, 214), (300, 188), (352, 208), (366, 254), (382, 266), (356, 268),
                 (300, 262), (232, 272)], sharp=(5, 6, 8), tension=0.55)
    p.shape(helm, IRON, depth=14, soft=6, hl=0.45, gloss=0.25, core=0.2)
    p.c.save()
    p.c.clipPath(helm, doAntiAlias=True)
    for (x, y, r) in ((264, 230, 14), (330, 220, 10), (346, 250, 12), (290, 250, 8)):
        p.fill(ellipse(x, y, r, r * 0.8), RUST, alpha=0.75, blur=4)
    p.c.restore()
    p.line([(300, 190), (304, 262)], light_of(IRON, 0.4), 3, 1.5, alpha=0.6)
    # dent + dangling cobweb strand
    p.line([(254, 268), (250, 300), (256, 330)], hx('d8d4cc'), 1.2, 0.4, alpha=0.6)


def draw_back(p: Painter):
    legs(p)
    bone(p, (374, 368), (418, 470), 16)
    bone(p, (418, 470), (446, 572), 14)
    sword(p)
    bone(p, (226, 368), (190, 470), 16)
    shield(p, front=False)
    # back: spine + shoulder blades seen through rags
    for k in range(14):
        y = 350 + k * 17
        p.shape(ellipse(300, y, 10, 8), BONE, depth=3, hl=0.3, ink_w=1.4)
    for side in (-1, 1):
        blade = blob([(300 + side * 20, 372), (300 + side * 70, 366), (300 + side * 60, 440), (300 + side * 26, 420)],
                     tension=0.5)
        p.shape(blade, BONE, depth=8, hl=0.35)
    for k in range(4):
        y = 452 + k * 18
        for side in (-1, 1):
            p.shape(taper([(300 + side * 10, y), (300 + side * 60, y + 10)], 8, 5), BONE_D, depth=3, ink_w=1.4)
    # shredded cloak remnant hanging from the belt
    rem = blob([(248, 540), (352, 540), (372, 640), (360, 720), (338, 680), (320, 760), (300, 690),
                (276, 750), (262, 680), (238, 720), (232, 640)], sharp=(3, 4, 5, 6, 7, 8, 9), tension=0.45)
    p.shape(rem, CLOTH, depth=16, soft=8, core=0.25)
    cloth_folds(p, rem, [[(270, 560), (262, 690)], [(330, 560), (340, 680)]], CLOTH)
    belt = blob([(250, 540), (352, 540), (354, 562), (248, 562)], sharp=(0, 1, 2, 3))
    p.shape(belt, hx('3a2c24'), depth=4, ink_w=1.8)
    # torn strip of cloak still clinging to one shoulder
    strip = blob([(320, 350), (372, 344), (384, 420), (378, 520), (360, 480), (350, 540), (336, 470)],
                 sharp=(3, 4, 5), tension=0.5)
    p.shape(strip, CLOTH, depth=12, soft=6)
    skull = blob([(258, 236), (300, 210), (344, 230), (356, 280), (340, 320), (300, 340), (260, 318), (246, 280)],
                 tension=0.55)
    p.shape(skull, BONE_D, depth=18, core=0.35, hl=0.3)
    p.line([(276, 300), (300, 316), (326, 300)], shadow_of(BONE, 0.7), 2.4, 1.0, alpha=0.7)
    helm = blob([(240, 262), (250, 214), (300, 188), (352, 208), (366, 254), (382, 266), (356, 268),
                 (300, 262), (232, 272)], sharp=(5, 6, 8), tension=0.55)
    p.shape(helm, IRON, depth=14, soft=6, hl=0.45, core=0.2)


CHARACTER = {
    'id': 'undead',
    'name': 'The Hollow Sentinel',
    'title': 'Undead Warden',
    'front': draw_front,
    'back': draw_back,
    'portrait': (200, 170, 400, 420),
    'team': 'monster',
    'faces': 'left',
    'ranged': False,
}
