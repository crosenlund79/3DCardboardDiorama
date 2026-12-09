"""Skrit Gnawtooth — the Ratman warrior. Hunched, rusty cleaver, patched buckler, long tail."""
from paintkit import *
from figure import *

FUR = hx('6a5c50')
FUR_D = hx('4a4038')
BELLY = hx('9b8a74')
PINK = hx('b0857a')
RAG = hx('7a6a48')
RAG2 = hx('5e4a36')
RUST = hx('7a5a44')
IRON = hx('6d6a66')
WOOD = hx('6a4a30')
EYE = hx('e04a30')
TOOTH = hx('e0cc98')


def tail(p):
    TP = [(286, 640), (210, 660), (140, 620), (104, 540), (112, 450), (150, 400), (176, 410)]
    t = taper(TP, 30, 5, n=70)
    p.shape(t, PINK, depth=8, soft=4, hl=0.35, core=0.2)
    pts = sample_curve(TP, 40)
    for i in range(3, len(pts) - 2, 3):
        x, y = pts[i]
        p.line([(x - 6, y - 5), (x + 6, y + 5)], shadow_of(PINK, 0.7), 1.6, 1.0, alpha=0.6)


def leg(p, hip, knee, hock, toe, d):
    lg = stroke_path([hip, knee, hock], [84, 50, 28])
    p.shape(lg, FUR, depth=16, core=0.25)
    p.clip_shade(lg, ellipse(knee[0], knee[1] + 40, 20, 60), FUR_D, alpha=0.6, blur=8)
    foot = taper([hock, ((hock[0] + toe[0]) / 2, (hock[1] + toe[1]) / 2 - 4), toe], 26, 14)
    p.shape(foot, PINK, depth=6, hl=0.3)
    for k in range(3):
        cx = toe[0] + d * (4 + k * 8)
        cy = toe[1] + 8 - k * 6
        claw = taper([(cx - d * 4, cy - 6), (cx + d * 10, cy + 2), (cx + d * 14, cy + 10)], 7, 1.5)
        p.shape(claw, hx('d6c8a8'), depth=2, ink_w=1.4)


def draw_front(p: Painter):
    tail(p)
    # back arm (viewer-left) raising the cleaver over the head
    p.shape(stroke_path([(340, 410), (262, 372), (236, 282)], [56, 42, 30]), FUR, depth=12, core=0.25)
    # cleaver
    handle = limb((236, 300), (226, 230), 16, 14)
    p.shape(handle, WOOD, depth=4, ink_w=1.8)
    blade = blob([(206, 236), (240, 226), (226, 120), (196, 70), (150, 66), (128, 100), (156, 128),
                  (150, 150), (176, 176), (184, 216)], sharp=(0, 1, 3, 4), tension=0.45)
    p.shape(blade, IRON, depth=10, soft=4, hl=0.55, gloss=0.25, core=0.2, ink_w=2.4)
    # rust blotches + notches + edge
    p.c.save()
    p.c.clipPath(blade, doAntiAlias=True)
    for (x, y, r) in ((170, 110, 18), (200, 170, 14), (150, 90, 10), (214, 120, 9)):
        p.fill(ellipse(x, y, r, r * 0.8), RUST, alpha=0.65, blur=4)
    p.line([(150, 70), (130, 102), (156, 130), (150, 152), (178, 180)], hx('c4c4bc'), 3.6, 2.0, alpha=0.85)
    p.c.restore()
    p.fill(ellipse(218, 214, 4, 4), hx('3a3430'))
    h = fist(234, 286, 20, d=-1)
    p.shape(h, PINK, depth=6, hl=0.3)
    # legs (digitigrade)
    leg(p, (300, 620), (248, 730), (246, 870), (210, 944), -1)
    leg(p, (352, 616), (392, 720), (352, 868), (396, 946), 1)
    # hunched torso
    torso = blob([(330, 376), (400, 362), (450, 400), (456, 470), (426, 552), (398, 640), (300, 652),
                  (272, 600), (262, 500), (276, 420)], tension=0.55)
    p.shape(torso, FUR, depth=26, core=0.3)
    belly = blob([(330, 470), (410, 470), (400, 580), (370, 630), (320, 630), (306, 560)], tension=0.55)
    p.shape(belly, BELLY, depth=12, soft=8, ink=False)
    # fur tufts along the back
    for k in range(6):
        x, y = 284 - k * 2 + (k * k) * 0.8, 424 + k * 34
        p.shape(blob([(x, y), (x - 22, y + 8), (x - 4, y + 20)], tension=0.4), FUR_D, depth=3, ink_w=1.4)
    # ragged loincloth + belt with trophies
    rag = blob([(286, 590), (412, 584), (420, 680), (396, 700), (380, 672), (356, 712), (332, 676),
                (310, 706), (290, 670)], sharp=(2, 3, 4, 5, 6, 7, 8), tension=0.45)
    p.shape(rag, RAG, depth=12, hl=0.3, core=0.2)
    cloth_folds(p, rag, [[(320, 600), (316, 690)], [(370, 600), (376, 690)]], RAG)
    belt = blob([(282, 576), (418, 570), (420, 598), (284, 604)], tension=0.4)
    p.shape(belt, RAG2, depth=5, hl=0.35, ink_w=1.8)
    for (x, y) in ((304, 600), (396, 596)):
        bone = taper([(x, y), (x + 4, y + 40)], 7, 6)
        p.shape(bone, hx('cfc2a0'), depth=3, ink_w=1.4)
        p.shape(ellipse(x + 4, y + 44, 7, 6), hx('cfc2a0'), depth=2, ink_w=1.2)
    # rusty pauldron on the front shoulder
    pa = blob([(396, 368), (448, 372), (472, 410), (460, 446), (430, 432), (404, 410)], tension=0.5)
    p.shape(pa, IRON, depth=10, gloss=0.3, hl=0.4)
    p.c.save()
    p.c.clipPath(pa, doAntiAlias=True)
    p.fill(ellipse(450, 420, 20, 14), RUST, alpha=0.7, blur=5)
    p.c.restore()
    for (x, y) in ((420, 384), (452, 400)):
        p.fill(ellipse(x, y, 3, 3), hx('2e2824'))
    # front arm (viewer-right) with patched buckler
    p.shape(stroke_path([(430, 420), (474, 500), (440, 560)], [52, 38, 30]), FUR, depth=12, core=0.2)
    buck = ellipse(440, 556, 62, 64)
    p.shape(buck, WOOD, depth=14, soft=6, hl=0.35, core=0.25, ink_w=2.6)
    p.c.save()
    p.c.clipPath(buck, doAntiAlias=True)
    for k in range(5):
        x = 384 + k * 26
        p.line([(x, 490), (x + 6, 624)], shadow_of(WOOD, 0.8), 2.2, 2.2, alpha=0.7)
    patch = rotated(rect(450, 520, 494, 566), 12, 472, 543)
    p.shape(patch, hx('5a6a5a'), depth=4, hl=0.3, ink_w=1.4)
    p.c.restore()
    p.stroke(buck, IRON, 6)
    p.stroke(buck, ink_of(IRON), 1.8)
    p.shape(ellipse(440, 556, 16, 16), IRON, depth=5, gloss=0.5, hl=0.5)
    p.fill(ellipse(440, 556, 10, 10), RUST, alpha=0.6, blur=2)
    # head: thrust forward with a long snout
    head = blob([(380, 268), (420, 250), (462, 268), (514, 300), (548, 324), (540, 342), (504, 350),
                 (468, 360), (426, 362), (388, 342), (372, 306)], tension=0.55)
    ears = [blob([(388, 272), (372, 210), (396, 196), (420, 222), (418, 262)], tension=0.6),
            blob([(424, 262), (440, 204), (468, 202), (474, 238), (452, 270)], tension=0.6)]
    p.shape(ears[0], FUR_D, depth=8)
    p.shape(blob([(390, 262), (380, 220), (396, 210), (410, 230), (408, 258)], tension=0.6), PINK, depth=4, ink=False)
    p.shape(head, FUR, depth=18, core=0.25)
    p.shape(ears[1], FUR, depth=8)
    p.shape(blob([(434, 256), (446, 216), (462, 214), (464, 240), (450, 262)], tension=0.6), PINK, depth=4, ink=False)
    # muzzle + nose + teeth
    muzzle = blob([(470, 318), (520, 314), (548, 326), (536, 344), (500, 348), (470, 340)], tension=0.55)
    p.shape(muzzle, BELLY, depth=8, ink=False)
    p.shape(ellipse(544, 324, 10, 8), hx('3a2426'), depth=3, gloss=0.6, ink_w=1.4)
    p.fill(poly([(502, 344), (512, 344), (508, 366)]), TOOTH)
    p.fill(poly([(514, 343), (523, 342), (520, 362)]), TOOTH)
    p.stroke(curve([(500, 346), (512, 350), (528, 344)]), hx('2a1c1c'), 2)
    # whiskers
    for k in range(3):
        p.line([(520, 326 + k * 5), (568, 314 + k * 12), (590, 312 + k * 18)], hx('d8cfc0'), 1.4, 0.4, alpha=0.75)
    # beady red eyes with glow
    p.glow(456, 298, 22, EYE, 0.5)
    p.fill(ellipse(456, 298, 7, 6), hx('2a0c08'))
    p.fill(ellipse(456, 297, 4.5, 4), EYE)
    p.fill(ellipse(454, 295, 1.6, 1.6), hx('ffe0c0'))
    p.line([(436, 284), (452, 284), (470, 292)], FUR_D, 4, 1.5)
    # scar across the head
    p.line([(404, 270), (420, 300), (430, 330)], hx('c8a898'), 2.2, 1.0, alpha=0.8)


def draw_back(p: Painter):
    leg(p, (300, 620), (248, 730), (246, 870), (210, 944), -1)
    leg(p, (352, 616), (392, 720), (352, 868), (396, 946), 1)
    # cleaver arm
    p.shape(stroke_path([(340, 410), (262, 372), (236, 282)], [56, 42, 30]), FUR, depth=12)
    blade = blob([(206, 236), (240, 226), (226, 120), (196, 70), (150, 66), (128, 100), (156, 128),
                  (150, 150), (176, 176), (184, 216)], sharp=(0, 1, 3, 4), tension=0.45)
    p.shape(blade, IRON, depth=10, soft=4, hl=0.5, core=0.2, ink_w=2.4)
    p.shape(fist(234, 286, 20, d=-1), PINK, depth=6)
    # buckler strapped side
    p.shape(limb((430, 420), (468, 500), 46, 36), FUR, depth=12)
    buck = ellipse(440, 556, 62, 64)
    p.shape(buck, WOOD, depth=14, soft=6, hl=0.3, ink_w=2.6)
    p.stroke(buck, IRON, 6)
    p.shape(rect(392, 540, 488, 566, 4), RAG2, depth=4, ink_w=1.6)
    torso = blob([(330, 376), (400, 362), (450, 400), (456, 470), (426, 552), (398, 640), (300, 652),
                  (272, 600), (262, 500), (276, 420)], tension=0.55)
    p.shape(torso, FUR, depth=26, core=0.3)
    # spine ridge of matted fur
    for k in range(8):
        x, y = 360 - k * 6, 390 + k * 30
        p.shape(blob([(x - 12, y), (x + 14, y + 2), (x, y + 30)], tension=0.4), FUR_D, depth=3, ink_w=1.4)
    rag = blob([(286, 590), (412, 584), (420, 680), (396, 700), (380, 672), (356, 712), (332, 676),
                (310, 706), (290, 670)], sharp=(2, 3, 4, 5, 6, 7, 8), tension=0.45)
    p.shape(rag, RAG, depth=12, hl=0.3)
    tail(p)
    head = blob([(380, 268), (420, 250), (462, 268), (514, 300), (548, 324), (540, 342), (504, 350),
                 (468, 360), (426, 362), (388, 342), (372, 306)], tension=0.55)
    p.shape(head, FUR_D, depth=18, core=0.25)
    for e in ([(388, 272), (372, 210), (396, 196), (420, 222), (418, 262)],
              [(424, 262), (440, 204), (468, 202), (474, 238), (452, 270)]):
        p.shape(blob(e, tension=0.6), FUR, depth=8)


CHARACTER = {
    'id': 'ratman',
    'name': 'Skrit Gnawtooth',
    'title': 'Ratman Warrior',
    'front': draw_front,
    'back': draw_back,
    'portrait': (340, 180, 560, 455),
    'team': 'monster',
    'faces': 'left',
    'ranged': False,
}
