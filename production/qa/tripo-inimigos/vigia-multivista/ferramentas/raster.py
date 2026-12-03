import numpy as np
def raster_faces(fids, F, UV, Vpos, W=2048, H=2048, attrs=None):
    """Rasteriza triangulos no espaco UV. Devolve mask (H,W) e attrs interpolados (H,W,3) (posicao 3D) e fid (H,W)."""
    mask = np.zeros((H, W), bool)
    pos = np.zeros((H, W, 3), np.float32)
    fid = -np.ones((H, W), np.int32)
    for f in fids:
        uv = UV[f].astype(np.float64)
        px = uv[:, 0] * W; py = (1 - uv[:, 1]) * H
        x0 = int(np.floor(px.min() - 0.5)); x1 = int(np.ceil(px.max() + 0.5))
        y0 = int(np.floor(py.min() - 0.5)); y1 = int(np.ceil(py.max() + 0.5))
        x0 = max(x0, 0); y0 = max(y0, 0); x1 = min(x1, W - 1); y1 = min(y1, H - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
        if abs(d) < 1e-12:
            continue
        l0 = ((py[1] - py[2]) * (gx - px[2]) + (px[2] - px[1]) * (gy - py[2])) / d
        l1 = ((py[2] - py[0]) * (gx - px[2]) + (px[0] - px[2]) * (gy - py[2])) / d
        l2 = 1 - l0 - l1
        e = 0.08
        ins = (l0 >= -e) & (l1 >= -e) & (l2 >= -e)
        if not ins.any():
            continue
        P = Vpos[F[f]]
        pp = l0[..., None] * P[0] + l1[..., None] * P[1] + l2[..., None] * P[2]
        sl = (slice(y0, y1 + 1), slice(x0, x1 + 1))
        m = mask[sl]; m[ins] = True
        pos[sl][ins] = pp[ins]
        fid[sl][ins] = f
    return mask, pos, fid
