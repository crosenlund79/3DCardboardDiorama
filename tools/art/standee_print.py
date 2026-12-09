"""
Turns raw front/back character paintings into print-ready standee textures:

  * derives a die-cut silhouette (art dilated by a border, closed to remove
    narrow gaps, hole-filled and smoothed, like a real die-cut card),
  * lays the art onto a cream card stock with a subtle printed edge,
  * builds the rear print so that it fits the *mirrored* silhouette exactly,
  * bleeds colour outside the cut so texture filtering never shows seams.

Outputs RGBA PNGs whose alpha is the cut line; the Godot `Standee` node
extracts its outline from that alpha at runtime.
"""
from __future__ import annotations

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from paintkit import noise_field

CREAM = np.array([236, 226, 203], np.float32)
CREAM_EDGE = np.array([206, 192, 166], np.float32)


def _disk(r):
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def cut_mask(alpha: np.ndarray, border=11, close=20, smooth=2.5) -> np.ndarray:
    art = alpha > 150
    # border: everything within `border` px of the art
    dist = ndi.distance_transform_edt(~art)
    m = dist <= border
    # morphological closing with a disk removes narrow slits (die-cut friendly)
    pad = close + 4
    mp = np.pad(m, pad)
    dist_out = ndi.distance_transform_edt(~mp)
    dil = dist_out <= close
    dist_in = ndi.distance_transform_edt(dil)
    clo = dist_in > close
    m = clo[pad:-pad, pad:-pad] | m
    m = ndi.binary_fill_holes(m)
    f = ndi.gaussian_filter(m.astype(np.float32), smooth)
    return f  # soft 0..1, threshold at .5 is the cut


def _over(dst_rgb, src_rgba):
    a = src_rgba[..., 3:4].astype(np.float32) / 255.0
    return dst_rgb * (1 - a) + src_rgba[..., :3].astype(np.float32) * a


def card_stock(h, w, seed):
    n = noise_field(h, w, ((20, 0.5), (2, 0.3), (0.6, 0.2)), seed)
    return CREAM[None, None, :] * (1.0 + 0.025 * n[..., None])


def make_prints(front: np.ndarray, back: np.ndarray | None, seed=0):
    h, w = front.shape[:2]
    fa = front[..., 3]
    union_alpha = fa.copy()
    if back is not None:
        union_alpha = np.maximum(union_alpha, back[:, ::-1, 3])
    soft = cut_mask(union_alpha)
    cut = soft > 0.5
    # printed edge: a slightly darker cream right at the cut so the edge reads
    dist_in = ndi.distance_transform_edt(cut)
    edge = np.clip(1.0 - (dist_in - 1.0) / 2.5, 0, 1)[..., None]

    def finish(art_rgba, cutm, edgew, seed_):
        rgb = card_stock(h, w, seed_)
        rgb = rgb * (1 - edgew * 0.55) + CREAM_EDGE[None, None, :] * (edgew * 0.55)
        rgb = _over(rgb, art_rgba)
        # bleed: outside the cut, extend the nearest inside colour
        idx = ndi.distance_transform_edt(~cutm, return_distances=False, return_indices=True)
        bled = rgb[idx[0], idx[1]]
        rgb = np.where(cutm[..., None], rgb, bled)
        out = np.zeros((h, w, 4), np.uint8)
        out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
        out[..., 3] = (cutm * 255).astype(np.uint8)
        return out

    front_out = finish(front, cut, edge, seed)

    back_out = None
    if back is not None:
        bcut = cut[:, ::-1]
        bedge = edge[:, ::-1]
        # rear art is clipped to the mirrored cut; unprinted card shows elsewhere
        b = back.copy()
        b[..., 3] = (b[..., 3].astype(np.float32) * bcut).astype(np.uint8)
        back_out = finish(b, bcut, bedge, seed + 7)
    return front_out, back_out


def save(arr, path):
    Image.fromarray(arr, 'RGBA').save(path, optimize=True)
