"""Construction de maillages en blocs : boites biseautees et voxels fusionnes."""
import math
import numpy as np


def rot2(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]])


def euler(rx=0, ry=0, rz=0):
    cx, sx, cy, sy = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    return rot2(rz) @ Y @ X


# ---- gabarit de boite biseautee : 24 sommets, 6 faces + 12 aretes + 8 coins
_SIGNS = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)


def _template():
    vid = lambda c, a: c * 3 + a
    pos = np.array([_SIGNS[c] * [1 if a == k else .8 for k in range(3)] for c in range(8) for a in range(3)])
    faces = []
    for a in range(3):
        b, d = [k for k in range(3) if k != a]
        for s in (-1, 1):
            cs = [c for c in range(8) if _SIGNS[c][a] == s]
            cs.sort(key=lambda c: math.atan2(_SIGNS[c][d], _SIGNS[c][b]))
            faces.append([vid(c, a) for c in cs])
    for a in range(3):
        for b in range(a + 1, 3):
            for sa in (-1, 1):
                for sb in (-1, 1):
                    c1, c2 = [c for c in range(8) if _SIGNS[c][a] == sa and _SIGNS[c][b] == sb]
                    faces.append([vid(c1, a), vid(c2, a), vid(c2, b), vid(c1, b)])
    for c in range(8):
        faces.append([vid(c, 0), vid(c, 1), vid(c, 2)])
    out, shade = [], []
    for f in faces:
        p = pos[f]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if n @ p.mean(0) < 0:
            f = f[::-1]
            n = -n
        n /= np.linalg.norm(n)
        out.append(f)
        shade.append(.90 + .10 * n[2] if n[2] >= 0 else .90 + .22 * n[2])
    return out, np.array(shade)


_BF, _BS = _template()
_BLOOPS = np.concatenate(_BF)
_BTOT = np.array([len(f) for f in _BF])


class Geo:
    """Accumule des faces, rangees par cle de palette."""

    def __init__(self):
        self.parts = {}

    def add(self, key, verts, loops, totals, shade):
        p = self.parts.setdefault(key, dict(v=[], l=[], t=[], c=[], n=0))
        p["v"].append(np.asarray(verts, float))
        p["l"].append(np.asarray(loops) + p["n"])
        p["t"].append(np.asarray(totals))
        shade = np.asarray(shade, float)
        if shade.ndim == 1:
            shade = np.repeat(shade[:, None], 3, 1)
        p["c"].append(shade)
        p["n"] += len(verts)

    def quads(self, key, quads, shade):
        quads = np.asarray(quads, float).reshape(-1, 4, 3)
        if len(quads):
            self.add(key, quads.reshape(-1, 3), np.arange(len(quads) * 4), np.full(len(quads), 4), shade)

    def box(self, key, center, size, shade=1.0, bevel=None, rot=None):
        h = np.asarray(size, float) / 2
        b = min(.12 * h.min() * 2, .9) if bevel is None else min(bevel, h.min() * .9)
        v = np.repeat(_SIGNS, 3, 0) * (h - b)
        k = np.tile(np.arange(3), 8)
        v[np.arange(24), k] = np.repeat(_SIGNS, 3, 0)[np.arange(24), k] * h[k]
        if rot is not None:
            v = v @ (rot2(rot) if np.isscalar(rot) else rot).T
        self.add(key, v + center, _BLOOPS, _BTOT, _BS * shade)

    def beam(self, key, a, b, w, shade=1.0, w2=None):
        """Poutre carree entre deux points."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = b - a
        L = np.linalg.norm(d)
        z = d / L
        x = np.cross([0, 0, 1.0] if abs(z[2]) < .95 else [0, 1.0, 0], z)
        x /= np.linalg.norm(x)
        self.box(key, (a + b) / 2, (w, w2 or w, L), shade, rot=np.stack([x, np.cross(z, x), z], 1))

    def voxels(self, keys, occ, shade, size, origin):
        """occ : 0 vide, i -> keys[i-1]. shade : niveaux entiers 0..7. Faces fusionnees."""
        size = np.broadcast_to(np.asarray(size, float), 3)
        origin = np.asarray(origin, float)
        code = np.where(occ > 0, occ * 8 + shade, 0).astype(int)
        pad = np.pad(code, 1)
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            for sgn in (1, -1):
                nb = np.roll(pad, -sgn, ax)[1:-1, 1:-1, 1:-1]
                m = np.where((code > 0) & (nb == 0), code, 0).transpose(ax, u, w)
                f = 1.0 if (ax == 2 and sgn > 0) else (.70 if ax == 2 else (.90 if ax == 0 else .86))
                acc = {}
                for i in np.flatnonzero(m.any((1, 2))):
                    for u0, w0, du, dw, c in greedy(m[i]):
                        p = np.zeros((4, 3))
                        p[:, ax] = i + (sgn > 0)
                        p[:, u] = [u0, u0 + du, u0 + du, u0]
                        p[:, w] = [w0, w0, w0 + dw, w0 + dw]
                        if sgn < 0:
                            p = p[::-1]
                        q = acc.setdefault(c // 8, ([], []))
                        q[0].append(p * size + origin)
                        q[1].append(f * (.72 + .04 * (c % 8)))
                for k, (q, s) in acc.items():
                    self.quads(keys[k - 1], q, np.array(s))

    def merge(self, other, loc=(0, 0, 0), yaw=0, scale=1.0):
        R = rot2(yaw)
        for key, p in other.parts.items():
            self.add(key, np.concatenate(p["v"]) * scale @ R.T + loc, np.concatenate(p["l"]),
                     np.concatenate(p["t"]), np.concatenate(p["c"]))
        return self

    def arrays(self):
        for key, p in self.parts.items():
            yield key, np.concatenate(p["v"]), np.concatenate(p["l"]), np.concatenate(p["t"]), np.concatenate(p["c"])


def greedy(m):
    """Decoupe une grille d'entiers en rectangles (u, w, du, dw, code)."""
    m = m.copy()
    U, W = m.shape
    out = []
    for u, w in zip(*np.nonzero(m)):
        c = m[u, w]
        if not c:
            continue
        dw = 1
        while w + dw < W and m[u, w + dw] == c:
            dw += 1
        du = 1
        while u + du < U and (m[u + du, w:w + dw] == c).all():
            du += 1
        m[u:u + du, w:w + dw] = 0
        out.append((u, w, du, dw, c))
    return out


# ---- bruit
def _hash(ix, iy, iz, seed):
    n = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0


def noise(x, y, z=0.0, seed=0):
    x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
    i = [np.floor(a).astype(np.int64) for a in (x, y, z)]
    f = [a - b for a, b in zip((x, y, z), i)]
    f = [t * t * (3 - 2 * t) for t in f]
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                r = r + _hash(i[0] + a, i[1] + b, i[2] + c, seed) * \
                    (f[0] if a else 1 - f[0]) * (f[1] if b else 1 - f[1]) * (f[2] if c else 1 - f[2])
    return r
