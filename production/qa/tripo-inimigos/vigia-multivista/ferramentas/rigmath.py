# -*- coding: utf-8 -*-
"""rigmath.py - matematica das poses do Vigia rigido (numpy puro; usado no Python do sistema, com scipy)."""
import json, math
import numpy as np
from scipy.spatial import cKDTree

def carrega(npz="mesh_rig.npz", pj="partes.json"):
    d = np.load(npz); V, F, fpart = d["V"].astype(np.float64), d["F"], d["fpart"]
    P = json.load(open(pj, encoding="utf-8"))
    vpart = -np.ones(len(V), np.int32)
    for k in range(3): vpart[F[:, k]] = fpart
    return V, F, vpart, P["partes"], P["ossos"]

def Rot(ax, deg):
    r = math.radians(deg); c, s = math.cos(r), math.sin(r)
    return {"X": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "Y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]),
            "Z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[ax]

class Rig:
    def __init__(self, npz="mesh_rig.npz", pj="partes.json"):
        self.V, self.F, self.vpart, self.PARTES, self.OSSOS = carrega(npz, pj)
        self.H = {o["nome"]: np.array(o["cabeca"]) for o in self.OSSOS}
        self.PAI = {o["nome"]: o["pai"] for o in self.OSSOS}
        self.ORD = [o["nome"] for o in self.OSSOS]
        iP = self.PARTES.index("Pendulo")
        self.rod = np.where((self.vpart == iP) & (self.V[:, 2] < 0.04))[0]          # haste + lente (abaixo da manga)
        self.outros = np.where(self.vpart != iP)[0]
        self._tree = None

    def compose(self, spec, dz=0.0, loc=None):
        loc = loc or {}; Mb = {}
        for b in self.ORD:
            R = np.eye(3)
            for ax, g in spec.get(b, []): R = Rot(ax, g) @ R
            h = self.H[b]; M = np.eye(4); M[:3, :3] = R; M[:3, 3] = h - R @ h
            if b in loc: M[:3, 3] += np.array(loc[b])
            Mb[b] = (Mb[self.PAI[b]] @ M) if self.PAI[b] else M
        if dz:
            T = np.eye(4); T[2, 3] = dz; Mb = {b: T @ m for b, m in Mb.items()}
        return Mb

    def verts(self, Mb, idx=None):
        W = self.V.copy()
        for i, n in enumerate(self.PARTES):
            m = self.vpart == i
            if n in Mb and m.any(): W[m] = self.V[m] @ Mb[n][:3, :3].T + Mb[n][:3, 3]
        return W

    def ground(self, spec, loc=None):
        W = self.verts(self.compose(spec, 0.0, loc)); dz = -0.5 - W[:, 2].min()
        return self.compose(spec, dz, loc), dz

    def folga(self, Mb):
        W = self.verts(Mb)
        t = cKDTree(W[self.outros]); d, j = t.query(W[self.rod])
        k = d.argmin(); return float(d[k]), self.PARTES[self.vpart[self.outros[j[k]]]]
