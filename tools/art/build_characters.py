"""Paint every character, print it onto card stock and export textures.

usage:  python3 tools/art/build_characters.py [char_id ...] [--preview out.png]
"""
import importlib
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from paintkit import Painter, gouache, grade_art  # noqa: E402
from standee_print import make_prints, save  # noqa: E402

W, H = 600, 1024
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'art', 'characters')
ALL = ['knight', 'ranger', 'wizard', 'rogue', 'ratman', 'undead']


def build(cid, seed):
    mod = importlib.import_module('char_' + cid)
    ch = mod.CHARACTER
    pf = Painter(W, H)
    ch['front'](pf)
    front = grade_art(gouache(pf.image(), seed=seed), seed=seed)
    back = None
    if ch.get('back'):
        pb = Painter(W, H, mirrored=True)
        ch['back'](pb)
        back = grade_art(gouache(pb.image(), seed=seed + 50), desat=0.3, seed=seed + 50)
    if ch.get('faces') == 'left':
        # monsters look left, toward the heroes; flipping both sides keeps the
        # rear print an exact mirror of the front cut
        front = front[:, ::-1].copy()
        back = back[:, ::-1].copy() if back is not None else None
        x0, y0, x1, y1 = ch['portrait']
        ch['portrait'] = (W - x1, y0, W - x0, y1)
    fp, bp = make_prints(front, back, seed=seed)
    save(fp, os.path.join(OUT, f'{cid}_front.png'))
    if bp is not None:
        save(bp, os.path.join(OUT, f'{cid}_back.png'))
    # portrait for the UI (taken from the front print, on a dark card)
    x0, y0, x1, y1 = ch['portrait']
    crop = fp[y0:y1, x0:x1].astype(np.float32)
    a = crop[..., 3:4] / 255.0
    bg = np.array([52, 44, 42], np.float32)
    rgb = crop[..., :3] * a + bg * (1 - a)
    por = Image.fromarray(rgb.astype(np.uint8), 'RGB').resize((160, int(160 * (y1 - y0) / (x1 - x0))), Image.LANCZOS)
    por.save(os.path.join(OUT, f'{cid}_portrait.png'))
    meta = {k: v for k, v in ch.items() if k not in ('front', 'back')}
    return fp, bp, meta


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    preview = None
    if '--preview' in sys.argv:
        preview = sys.argv[sys.argv.index('--preview') + 1]
        args = [a for a in args if a != preview]
    ids = args or ALL
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    metas = {}
    for i, cid in enumerate(ids):
        fp, bp, meta = build(cid, seed=ALL.index(cid) * 101 + 7)
        metas[cid] = meta
        for img in (fp, bp):
            if img is None:
                continue
            bg = np.zeros((H, W, 3), np.float32)
            bg[:] = (70, 74, 80)
            a = img[..., 3:4] / 255.0
            tiles.append((img[..., :3] * a + bg * (1 - a)).astype(np.uint8))
    if len(ids) == len(ALL):
        with open(os.path.join(OUT, 'characters.json'), 'w') as f:
            json.dump({cid: metas[cid] for cid in ALL}, f, indent=1)
    if preview:
        sheet = np.concatenate(tiles, axis=1)
        im = Image.fromarray(sheet)
        scale = min(1.0, 2400 / im.width)
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        im.save(preview)


if __name__ == '__main__':
    main()
