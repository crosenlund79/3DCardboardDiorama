"""Wren Ashvale — the Ranger. Deep hood, longbow, quiver, weathered cloak."""
from paintkit import *
from figure import *

CLOAK = hx('3f4a34')
CLOAK_IN = hx('2c3326')
JERKIN = hx('6a4a32')
LEATHER = hx('4a3426')
TROUSER = hx('3d3a36')
BOOT = hx('3a2a20')
SKIN = hx('b98a6c')
SCARF = hx('7a6a52')
BOW = hx('7b5634')
FLETCH = hx('d6cdb4')
FLETCH2 = hx('8f3b2e')


def bow_path():
    top, mid, bot = (470, 150), (512, 500), (470, 870)
    return taper([top, (498, 300), mid, (498, 700), bot], 7, 7, wmid=15, n=60)


def quiver(p, back=False):
    q = blob([(196, 262), (232, 250), (276, 560), (246, 574)], sharp=(0, 1, 2, 3))
    q = rotated(q, 0, 236, 400)
    # arrows sticking out above the shoulder
    for k, (x, y) in enumerate(((186, 196), (204, 182), (222, 190), (240, 178))):
        shaft = taper([(x + 12, y + 80), (x, y)], 3.2, 3.2)
        p.shape(shaft, hx('a98a5c'), depth=2, hl=0.0, ink_w=1.2)
        f = blob([(x - 1, y + 2), (x - 9, y - 22), (x + 2, y - 34), (x + 9, y - 20)], tension=0.5)
        p.shape(f, FLETCH if k % 2 else FLETCH2, depth=4, soft=2, hl=0.3, ink_w=1.4)
    p.shape(q, LEATHER, depth=10, hl=0.35)
    p.stroke(curve([(200, 290), (236, 280)]), hx('8a6a40'), 4)
    p.stroke(curve([(226, 520), (264, 512)]), hx('8a6a40'), 4)


def legs(p):
    for hip, knee, ankle, d in (((262, 598), (240, 776), (226, 934), -1), ((338, 598), (364, 772), (384, 930), 1)):
        thigh = limb(hip, knee, 70, 50, bulge=0.12)
        p.shape(thigh, TROUSER, depth=18)
        boot = taper([(knee[0], knee[1] - 12), ((knee[0] + ankle[0]) / 2, (knee[1] + ankle[1]) / 2), ankle],
                     54, 42, wmid=50, n=24)
        p.shape(boot, BOOT, depth=12, hl=0.35, gloss=0.15)
        # folded cuff
        cuff = blob([(knee[0] - 30, knee[1] - 22), (knee[0] + 30, knee[1] - 24), (knee[0] + 32, knee[1] + 6),
                     (knee[0] - 32, knee[1] + 8)], tension=0.4)
        p.shape(cuff, hx('4b3a2c'), depth=6, hl=0.4, ink_w=2.0)
        f = foot_shape((ankle[0], ankle[1] + 6), d, length=50, height=38, width=26)
        p.shape(f, BOOT, depth=8, hl=0.35)
        sole(p, (ankle[0], ankle[1] + 6), d, length=50, height=38, width=26)
        for k in range(2):
            p.line([(knee[0] - 20, knee[1] + 40 + k * 46), (knee[0] + 20, knee[1] + 46 + k * 46)],
                   hx('6a5038'), 3, 3, alpha=0.8)


def draw_front(p: Painter):
    # cloak back panel, sweeping to viewer-left
    cloak = blob([(228, 270), (356, 270), (390, 420), (404, 620), (392, 760), (330, 790), (250, 800),
                  (170, 830), (118, 800), (140, 640), (170, 440)], tension=0.55)
    p.shape(cloak, CLOAK_IN, depth=24, soft=12, shade=0.6)
    quiver(p)
    legs(p)
    # torso / jerkin
    torso = blob([(226, 318), (366, 318), (378, 430), (362, 540), (372, 640), (300, 656), (226, 640),
                  (238, 540), (220, 430)], tension=0.5)
    p.shape(torso, JERKIN, depth=20, core=0.25)
    # jerkin laces + stitched panels
    p.line([(296, 340), (300, 520)], shadow_of(JERKIN, 0.8), 3, 2, alpha=0.8)
    for k in range(6):
        y = 352 + k * 26
        p.line([(286, y), (310, y + 10)], hx('c2a57a'), 1.8, 1.8, alpha=0.8)
        p.line([(310, y), (286, y + 10)], hx('c2a57a'), 1.8, 1.8, alpha=0.8)
    cloth_folds(p, torso, [[(252, 560), (246, 640)], [(342, 560), (350, 640)]], JERKIN)
    # belt & pouches
    belt = blob([(232, 534), (368, 534), (372, 560), (230, 560)], sharp=(0, 1, 2, 3))
    p.shape(belt, LEATHER, depth=5, hl=0.4, ink_w=2.0)
    p.shape(rect(290, 530, 312, 564, 3), hx('8c8a80'), depth=4, gloss=0.5, ink_w=1.8)
    pouch = blob([(330, 556), (366, 556), (370, 600), (352, 610), (332, 600)], tension=0.5)
    p.shape(pouch, hx('5b4130'), depth=8, hl=0.4)
    p.shape(blob([(240, 556), (268, 556), (270, 590), (242, 592)], tension=0.4), hx('5b4130'), depth=8)
    # baldric strap across chest
    strap = taper([(226, 330), (300, 430), (370, 520)], 14, 14, cap=False)
    p.shape(strap, LEATHER, depth=5, hl=0.35, ink_w=2.0)
    # ---- left arm (viewer-left), relaxed, holding an arrow ----
    p.shape(limb((232, 340), (202, 450), 50, 40, bulge=0.15), JERKIN, depth=14)
    p.shape(limb((202, 450), (196, 552), 42, 36), hx('5a4030'), depth=12)
    bracer = limb((200, 480), (196, 540), 44, 40)
    p.shape(bracer, LEATHER, depth=8, hl=0.4)
    arrow = taper([(150, 640), (240, 500)], 3.4, 3.4)
    p.shape(arrow, hx('a98a5c'), depth=2, ink_w=1.2)
    head = poly([(240, 500), (236, 486), (252, 480), (248, 494)])
    p.shape(head, hx('8a8e90'), depth=2, ink_w=1.2)
    p.shape(blob([(150, 640), (140, 668), (148, 676), (160, 648)]), FLETCH2, depth=2, ink_w=1.2)
    h = fist(196, 566, 19, d=-1)
    p.shape(h, SKIN, depth=8, hl=0.35)
    # ---- right arm (viewer-right), holding the bow ----
    p.shape(limb((362, 340), (418, 440), 50, 40, bulge=0.15), JERKIN, depth=14)
    p.shape(limb((418, 440), (494, 500), 40, 34), hx('5a4030'), depth=10)
    p.shape(limb((434, 452), (482, 492), 42, 38), LEATHER, depth=8, hl=0.4)
    # bow
    bow = bow_path()
    p.shape(bow, BOW, depth=5, soft=2, hl=0.6, hl_depth=4, ink_w=2.0)
    for y0 in (160, 852):
        p.shape(ellipse(470 + 2, y0, 7, 9), hx('d8ccb0'), depth=2, ink_w=1.4)
    p.stroke(curve([(470, 152), (470, 868)]), hx('ddd4bc'), 1.6)
    grip = limb((511, 470), (511, 530), 20, 20)
    p.shape(grip, hx('4a3020'), depth=4, ink_w=1.8)
    hand = fist(506, 500, 20, d=1)
    p.shape(hand, SKIN, depth=8, hl=0.35)
    knuckles(p, 506, 500, 20, ink_of(SKIN))
    # ---- cloak front edges and mantle ----
    front_edge = blob([(356, 280), (396, 330), (410, 440), (398, 520), (380, 470), (366, 380)], tension=0.55)
    p.shape(front_edge, CLOAK, depth=12, soft=6)
    mantle = blob([(230, 292), (300, 300), (372, 292), (404, 330), (412, 400), (386, 386), (362, 424),
                   (330, 404), (300, 440), (270, 404), (238, 426), (214, 388), (190, 402), (196, 334)],
                  sharp=(4, 5, 6, 7, 8, 9, 10, 11, 12), tension=0.5)
    p.shape(mantle, CLOAK, depth=18, soft=8, core=0.25)
    cloth_folds(p, mantle, [[(240, 316), (226, 400)], [(300, 320), (300, 420)], [(356, 316), (372, 400)]], CLOAK)
    # clasp
    p.shape(ellipse(300, 318, 11, 11), hx('a08a5a'), depth=4, gloss=0.5, ink_w=1.8)
    # ---- hood + face ----
    hood_back = blob([(232, 182), (262, 140), (236, 104), (300, 126), (344, 144), (376, 196), (374, 280),
                      (340, 312), (252, 314), (222, 270)], sharp=(2,), tension=0.55)
    p.shape(hood_back, CLOAK, depth=20, soft=8, core=0.3)
    # face recess
    recess = blob([(258, 196), (330, 190), (352, 240), (344, 292), (300, 304), (262, 290), (250, 240)], tension=0.6)
    p.fill(recess, hx('1d1a18'))
    face_clip = recess
    p.c.save()
    p.c.clipPath(face_clip, doAntiAlias=True)
    face_3q(p, 304, 252, s=0.82, skin=SKIN, d=1, mouth=False)
    # hood shadow over the eyes
    p.fill(ellipse(304, 200, 66, 34), hx('0e0b0a'), alpha=0.85, blur=9)
    # scarf over mouth
    scarf = blob([(256, 262), (346, 258), (352, 300), (300, 316), (252, 300)], tension=0.5)
    p.shape(scarf, SCARF, depth=8, hl=0.35, ink_w=1.8)
    p.line([(262, 282), (300, 290), (344, 280)], shadow_of(SCARF, 0.8), 2.2, 1.2, alpha=0.7)
    p.c.restore()
    p.stroke(recess, hx('1d1a18'), 3)
    # hood rim highlight & point
    p.line([(258, 196), (290, 176), (334, 180), (356, 236)], light_of(CLOAK, 0.4), 3.4, 1.2, alpha=0.6)
    # stray hair strand
    p.line([(262, 250), (256, 276), (262, 296)], hx('5a3c26'), 3, 1, alpha=0.9)


def draw_back(p: Painter):
    legs(p)
    bow = bow_path()
    p.shape(bow, BOW, depth=5, soft=2, hl=0.5, ink_w=2.0)
    p.stroke(curve([(470, 152), (470, 868)]), hx('ddd4bc'), 1.6)
    p.shape(limb((362, 340), (418, 440), 50, 40), JERKIN, depth=14)
    p.shape(limb((418, 440), (500, 500), 40, 34), hx('5a4030'), depth=10)
    p.shape(fist(506, 500, 20, d=1), SKIN, depth=8)
    p.shape(limb((232, 340), (202, 450), 50, 40), JERKIN, depth=14)
    p.shape(limb((202, 450), (196, 552), 42, 36), hx('5a4030'), depth=12)
    p.shape(fist(196, 566, 19, d=-1), SKIN, depth=8)
    cloak = blob([(214, 280), (370, 280), (404, 420), (414, 620), (400, 780), (330, 806), (250, 812),
                  (170, 840), (112, 808), (132, 640), (160, 440)], tension=0.55)
    p.shape(cloak, CLOAK, depth=24, soft=12, shade=0.6)
    cloth_folds(p, cloak, [[(250, 360), (226, 560), (196, 800)], [(300, 380), (296, 600), (290, 800)],
                           [(352, 360), (372, 560), (380, 760)], [(206, 420), (166, 620), (140, 790)]], CLOAK, w=7)
    # ragged hem
    for k in range(9):
        x = 140 + k * 30
        p.fill(poly([(x, 790 + (k % 3) * 8), (x + 14, 826 + (k % 2) * 10), (x + 28, 796)]), CLOAK)
    quiver(p, back=True)
    hood = blob([(232, 182), (262, 140), (236, 104), (300, 126), (344, 144), (376, 196), (380, 290),
                 (340, 330), (252, 330), (220, 270)], sharp=(2,), tension=0.55)
    p.shape(hood, CLOAK, depth=20, soft=8, core=0.3)
    cloth_folds(p, hood, [[(290, 160), (300, 250), (300, 320)], [(250, 200), (246, 300)]], CLOAK)


CHARACTER = {
    'id': 'ranger',
    'name': 'Wren Ashvale',
    'title': 'Warden of the Greywood',
    'front': draw_front,
    'back': draw_back,
    'portrait': (200, 110, 400, 360),
    'team': 'hero',
    'ranged': True,
}
