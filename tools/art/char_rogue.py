"""Nyx Calloway — the Rogue. Low crouch, twin daggers, hood and a trailing crimson scarf."""
from paintkit import *
from figure import *

LEATHER = hx('3b3236')
LEATHER2 = hx('4c3c3a')
HOOD = hx('35363e')
SCARF = hx('84302c')
SKIN = hx('c49a80')
STEEL = hx('a2a7aa')
BOOT = hx('2b2224')
STRAP = hx('5e4430')
HAIR = hx('2a1f1c')


def dagger(p, grip, tip, w=10, guard=22):
    gx, gy = grip
    dx, dy = tip[0] - gx, tip[1] - gy
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    blade = poly([(gx + nx * w, gy + ny * w), (gx + ux * L * 0.75 + nx * w * 0.8, gy + uy * L * 0.75 + ny * w * 0.8),
                  tip, (gx + ux * L * 0.7 - nx * w * 0.5, gy + uy * L * 0.7 - ny * w * 0.5), (gx - nx * w, gy - ny * w)])
    p.shape(blade, STEEL, depth=5, soft=2, hl=0.8, hl_depth=5, gloss=0.3, ink_w=2.0)
    p.line([(gx + ux * 10 + nx * 3, gy + uy * 10 + ny * 3), (tip[0] - ux * 14, tip[1] - uy * 14)], hx('f0f0ea'), 1.8, 0.5, alpha=0.8)
    cg = taper([(gx - nx * guard, gy - ny * guard), (gx + nx * guard, gy + ny * guard)], 8, 8, wmid=10)
    p.shape(cg, hx('6a5a48'), depth=3, hl=0.5, ink_w=1.8)
    hilt = limb((gx, gy), (gx - ux * 40, gy - uy * 40), 10, 10)
    p.shape(hilt, STRAP, depth=3, ink_w=1.8)
    p.shape(ellipse(gx - ux * 46, gy - uy * 46, 8, 8), hx('7a6a50'), depth=3, gloss=0.5, ink_w=1.6)


def legs(p):
    # back leg (viewer-left), extended behind
    thigh = limb((272, 600), (218, 744), 64, 50, bulge=0.1)
    p.shape(thigh, LEATHER2, depth=16)
    shin = limb((218, 744), (178, 900), 50, 40, bulge=0.12)
    p.shape(shin, BOOT, depth=12, hl=0.3)
    f = foot_shape((170, 912), -1, length=48, height=36, width=24)
    p.shape(f, BOOT, depth=8, hl=0.3)
    sole(p, (170, 912), -1, length=48, height=36, width=24)
    # front leg (viewer-right), bent forward
    thigh = limb((330, 604), (412, 690), 68, 52, bulge=0.15)
    p.shape(thigh, LEATHER2, depth=16, core=0.25)
    shin = limb((412, 690), (414, 900), 54, 42, bulge=0.12)
    p.shape(shin, BOOT, depth=12, hl=0.3)
    p.shape(ellipse(412, 690, 28, 24), LEATHER, depth=8, hl=0.4)   # knee pad
    for y in (760, 820):
        p.line([(392, y), (436, y + 6)], STRAP, 3.5, 3.5)
    f = foot_shape((416, 912), 1, length=54, height=36, width=24)
    p.shape(f, BOOT, depth=8, hl=0.3)
    sole(p, (416, 912), 1, length=54, height=36, width=24)


def draw_front(p: Painter):
    # scarf tail streaming behind
    tail = union(taper([(290, 392), (230, 384), (170, 404), (112, 396), (64, 412)], 30, 6, n=40),
                 taper([(270, 400), (210, 418), (150, 446), (96, 448)], 22, 4, n=40))
    p.shape(tail, SCARF, depth=12, soft=5, core=0.25)
    # short ragged cloak behind
    cloak = blob([(250, 380), (330, 380), (320, 520), (280, 640), (230, 690), (196, 660), (170, 694),
                  (150, 640), (180, 520)], sharp=(4, 5, 6), tension=0.5)
    p.shape(cloak, HOOD, depth=18, soft=9)
    legs(p)
    # torso leaning forward
    torso = blob([(252, 396), (344, 384), (380, 440), (370, 540), (346, 612), (264, 616), (238, 540),
                  (234, 450)], tension=0.5)
    p.shape(torso, LEATHER, depth=20, core=0.3)
    # cross straps + buckles + knife sheaths
    for a, b in (((248, 420), (360, 600)), ((356, 412), (256, 600))):
        p.shape(taper([a, b], 13, 13, cap=False), STRAP, depth=4, hl=0.35, ink_w=1.8)
    p.shape(rect(296, 496, 316, 516, 3), hx('8a8070'), depth=3, gloss=0.5, ink_w=1.6)
    for k in range(4):
        p.fill(ellipse(262 + k * 26, 448 + k * 40, 2.6, 2.6), hx('a39880'))
    sash = blob([(258, 560), (356, 552), (362, 584), (262, 594)], tension=0.4)
    p.shape(sash, SCARF, depth=6, hl=0.35)
    p.shape(taper([(270, 584), (262, 640), (246, 680)], 18, 8), SCARF, depth=6, ink_w=1.8)
    # back arm (viewer-left) with reverse-grip dagger pointing down/back
    p.shape(stroke_path([(256, 420), (212, 506), (196, 590)], [48, 38, 34]), LEATHER, depth=12)
    p.shape(limb((206, 540), (196, 586), 42, 38), STRAP, depth=6, hl=0.4)   # bracer
    dagger(p, (192, 610), (130, 716), w=9, guard=18)
    h = fist(194, 604, 19, d=-1)
    p.shape(h, SKIN, depth=7, hl=0.3)
    knuckles(p, 194, 604, 19, ink_of(SKIN), d=-1)
    # front arm (viewer-right), dagger raised forward
    p.shape(stroke_path([(350, 410), (420, 482), (480, 436)], [50, 40, 34]), LEATHER, depth=12)
    p.shape(limb((440, 466), (474, 440), 42, 38), STRAP, depth=6, hl=0.4)
    dagger(p, (488, 420), (568, 318), w=10, guard=20)
    h = fist(486, 428, 20, d=1)
    p.shape(h, SKIN, depth=7, hl=0.3)
    knuckles(p, 486, 428, 20, ink_of(SKIN))
    # hood + face
    hood = blob([(258, 330), (282, 270), (330, 246), (382, 262), (408, 316), (402, 380), (366, 410),
                 (290, 414), (250, 384)], tension=0.55)
    p.shape(hood, HOOD, depth=20, soft=9, core=0.3)
    recess = blob([(304, 300), (370, 292), (396, 330), (388, 380), (350, 398), (312, 386), (296, 344)], tension=0.6)
    p.fill(recess, hx('1a1618'))
    p.c.save()
    p.c.clipPath(recess, doAntiAlias=True)
    # tilted, sharp-eyed face
    face_3q(p, 352, 344, s=0.78, skin=SKIN, d=1, mouth=False, brow=hx('241a18'))
    p.fill(ellipse(350, 304, 60, 24), hx('100c0d'), alpha=0.75, blur=7)
    # hair fringe
    fr = blob([(300, 296), (340, 290), (384, 300), (372, 316), (350, 312), (336, 332), (322, 314), (306, 330)],
              tension=0.5)
    p.shape(fr, HAIR, depth=6, hl=0.3, ink_w=1.4)
    # mask over nose/mouth
    mask = blob([(300, 352), (392, 346), (396, 380), (350, 402), (304, 392)], tension=0.5)
    p.shape(mask, SCARF, depth=8, hl=0.35, ink_w=1.6)
    p.c.restore()
    p.stroke(recess, hx('1a1618'), 3)
    p.line([(304, 300), (340, 284), (380, 290), (398, 328)], light_of(HOOD, 0.4), 3, 1, alpha=0.6)
    # scarf wrapped at the neck
    wrap = blob([(286, 392), (360, 394), (376, 420), (300, 430), (272, 414)], tension=0.5)
    p.shape(wrap, SCARF, depth=8, hl=0.4)


def draw_back(p: Painter):
    legs(p)
    p.shape(limb((350, 410), (420, 480), 48, 40), LEATHER, depth=12)
    p.shape(limb((420, 480), (478, 436), 40, 34), LEATHER2, depth=10)
    dagger(p, (488, 420), (568, 318), w=10, guard=20)
    p.shape(fist(486, 428, 20, d=1), SKIN, depth=7)
    p.shape(limb((256, 420), (212, 506), 46, 38), LEATHER, depth=12)
    p.shape(limb((212, 506), (196, 588), 40, 34), LEATHER2, depth=10)
    dagger(p, (192, 610), (130, 716), w=9, guard=18)
    p.shape(fist(194, 604, 19, d=-1), SKIN, depth=7)
    torso = blob([(252, 396), (344, 384), (380, 440), (370, 540), (346, 612), (264, 616), (238, 540),
                  (234, 450)], tension=0.5)
    p.shape(torso, LEATHER, depth=20, core=0.3)
    # sheathed knives across the lower back
    for k in range(3):
        sh = rotated(rect(262, 548 + k * 8, 362, 562 + k * 8, 4), -8 + k * 3, 312, 556)
        p.shape(sh, STRAP if k != 1 else hx('3e2e24'), depth=4, hl=0.3, ink_w=1.6)
    cloak = blob([(240, 380), (340, 380), (336, 520), (296, 650), (240, 700), (200, 668), (166, 704),
                  (140, 650), (176, 520)], sharp=(4, 5, 6), tension=0.5)
    p.shape(cloak, HOOD, depth=18, soft=9)
    cloth_folds(p, cloak, [[(260, 420), (230, 560), (210, 670)], [(300, 420), (290, 560)]], HOOD)
    tail = union(taper([(290, 392), (230, 384), (170, 404), (112, 396), (64, 412)], 30, 6, n=40),
                 taper([(270, 400), (210, 418), (150, 446), (96, 448)], 22, 4, n=40))
    p.shape(tail, SCARF, depth=12, soft=5, core=0.25)
    hood = blob([(258, 330), (282, 270), (330, 246), (382, 262), (408, 316), (402, 380), (366, 410),
                 (290, 414), (250, 384)], tension=0.55)
    p.shape(hood, HOOD, depth=20, soft=9, core=0.3)
    cloth_folds(p, hood, [[(320, 262), (322, 330), (316, 400)]], HOOD)


CHARACTER = {
    'id': 'rogue',
    'name': 'Nyx Calloway',
    'title': 'Knife of the Lantern Guild',
    'front': draw_front,
    'back': draw_back,
    'portrait': (240, 220, 440, 470),
    'team': 'hero',
    'ranged': False,
}
