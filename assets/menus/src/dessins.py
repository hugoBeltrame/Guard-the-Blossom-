"""Dessine tout le pixel art des menus : décor, logo, icônes, cadres. Chaque dessin est une image RGBA."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[1]
D = {}


def hexa(c, a=255):
    return (int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16), a)


def toile(l, h):
    return np.zeros((h, l, 4), np.uint8)


def bruit(x, y, g=0):
    n = (x * 374761393 + y * 668265263 + g * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535


def rect(t, x, y, l, h, c):
    H, L = t.shape[:2]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(L, x + l), min(H, y + h)
    if x1 > x0 and y1 > y0:
        t[y0:y1, x0:x1] = hexa(c) if isinstance(c, str) else c


def coller(t, s, x, y):
    H, L = t.shape[:2]
    h, l = s.shape[:2]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(L, x + l), min(H, y + h)
    if x1 <= x0 or y1 <= y0:
        return
    m = s[y0 - y:y1 - y, x0 - x:x1 - x]
    v = m[..., 3] > 0
    t[y0:y1, x0:x1][v] = m[v]


def contour(t, c="#1a0f2e", diag=False):
    """Agrandit la toile d'un pixel et entoure le dessin."""
    h, l = t.shape[:2]
    s = toile(l + 2, h + 2)
    a = np.zeros((h + 2, l + 2), bool)
    a[1:-1, 1:-1] = t[..., 3] > 0
    b = a.copy()
    dirs = [(0, 1), (0, -1), (1, 0), (-1, 0)] + ([(1, 1), (1, -1), (-1, 1), (-1, -1)] if diag else [])
    for dy, dx in dirs:
        b |= np.roll(np.roll(a, dy, 0), dx, 1)
    s[b] = hexa(c)
    s[1:-1, 1:-1][t[..., 3] > 0] = t[t[..., 3] > 0]
    return s


def gris(t):
    """La version morte : cendre et violet éteint, comme la map corrompue."""
    s = t.copy()
    f = t[..., :3].astype(np.float32)
    g = f @ np.array([.35, .5, .15], np.float32)
    g = np.clip((g - 30) * .62 + 18, 8, 190)
    for k, m in enumerate((1.0, .95, 1.04)):
        s[..., k] = np.clip(g * m, 0, 255)
    return s


# ------------------------------------------------------------------ décor
def bloc(t, x, y, l, h, c, clair, sombre, g=0):
    """Un bloc de pierre avec lumière en haut à gauche et ombre en bas."""
    rect(t, x, y, l, h, c)
    rect(t, x, y, l, 1, clair)
    rect(t, x, y, 1, h, clair)
    rect(t, x, y + h - 1, l, 1, sombre)
    rect(t, x + l - 1, y, 1, h, sombre)
    for i in range(l * h // 45):
        bx, by = x + 1 + int(bruit(i, x, y) * max(1, l - 4)), y + 1 + int(bruit(i, y, x + 9) * max(1, h - 3))
        rect(t, bx, by, 2, 1, sombre if bruit(bx, by) > .5 else clair)


ROCHES = {
    "brun": (("#6b4a4f", "#8a6262", "#452c3c"), ("#5c3e49", "#7a5560", "#3a2434"), ("#7a5552", "#99706a", "#4e3340")),
    "orange": (("#d9642c", "#f28a45", "#a13f22"), ("#c75426", "#e67a3c", "#90361f"), ("#e57838", "#ffa05c", "#b04a26")),
    "nuit": (("#3a2b4e", "#514069", "#271b3a"), ("#322547", "#483860", "#211633"), ("#43335a", "#5b4a76", "#2c2042")),
    "gris": (("#8d86a8", "#aea8c6", "#645c82"), ("#7f789c", "#a29bbb", "#5a5277"), ("#9992b3", "#bcb6d2", "#6e668c")),
}


def herbe(t, x, y, l, g=0):
    rect(t, x, y, l, 4, "#4fb82a")
    rect(t, x, y, l, 1, "#8be04a")
    for i in range(l):
        if bruit(x + i, y, g) > .5:
            rect(t, x + i, y + 4, 1, 1 + int(bruit(x + i, y, g + 1) * 3), "#3a9626")
        if bruit(x + i, y, g + 2) > .8:
            rect(t, x + i, y + 2, 1, 1, "#36902a")


def colonne(t, x, sol, l, h, roche, neige=False, gazon=True, g=0):
    y, k = sol, 0
    while y > sol - h:
        bh = 9 + int(bruit(x, k, g) * 6)
        dx = int((bruit(x, k, g + 3) - .5) * 5)
        bx, n = x + dx, 0
        while bx < x + dx + l:
            bl = min(10 + int(bruit(bx, k, g + 5) * 9), x + dx + l - bx)
            if bl > 1:
                bloc(t, bx, y - bh, bl, bh, *ROCHES[roche][int(bruit(bx, y, g) * 3) % 3])
            bx += bl
            n += 1
        y -= bh
        k += 1
    if gazon:
        herbe(t, x - 2, y - 1, l + 5, g)
    if neige:
        for i, (r, e) in enumerate(((l + 2, 7), (l - 5, 7), (l - 12, 8))):
            if r > 3:
                nx, ny = x + (l - r) // 2, y - 5 - i * 7
                rect(t, nx, ny, r, e, "#f4f1ff")
                rect(t, nx, ny + e - 2, r, 2, "#c9c2ee")
                rect(t, nx + r - 2, ny, 2, e, "#c9c2ee")
        for i in range(0, l, 3):
            rect(t, x - 1 + i, y + 2, 2, 2 + int(bruit(i, x) * 5), "#e4defc")
    return y


def montagnes():
    t = toile(640, 110)
    for x in range(-10, 650, 13):
        d = abs(x - 330) / 330
        h = 22 + 42 * d + 30 * bruit(x, 1, 4)
        if bruit(x, 7) > .72:
            h += 22
        colonne(t, x, 112, 17, int(min(h, 78)), "nuit", neige=h > 62, gazon=False, g=11)
    # brume violette qui éloigne les montagnes
    m = t[..., 3] > 0
    b = np.array([176, 84, 226], np.float32)
    k = np.linspace(.18, .55, 110)[:, None, None]
    t[..., :3] = np.where(m[..., None], t[..., :3] * (1 - k) + b * k, 0).astype(np.uint8) // 6 * 6
    D["montagnes"] = t


def falaises():
    t = toile(640, 150)
    s = 152
    for x, l, h, r, n in ((-8, 30, 84, "brun", 1), (22, 26, 62, "brun", 0), (46, 30, 100, "brun", 1), (96, 28, 78, "orange", 0),
                          (120, 30, 48, "brun", 0), (148, 24, 30, "gris", 0), (172, 30, 20, "brun", 0),
                          (430, 28, 22, "brun", 0), (456, 26, 36, "gris", 0), (480, 30, 60, "brun", 0), (508, 24, 92, "orange", 0),
                          (550, 30, 108, "brun", 1), (578, 28, 70, "brun", 0), (604, 40, 92, "orange", 0)):
        colonne(t, x, s, l, h, r, neige=bool(n), g=x)
    D["falaises"] = t


def ile(nom, l, g):
    t = toile(l + 12, 104)
    cx = (l + 12) // 2
    y = 44
    for k in range(5):
        r = int(l * (1 - k * .21))
        x, bh = cx - r // 2, 12 if k < 4 else 9
        roche = "orange" if k < 2 else "gris" if k % 2 == 0 else "orange"
        while x < cx + r // 2:
            bl = min(11 + int(bruit(x, k, g) * 8), cx + r // 2 - x)
            if bl > 1:
                bloc(t, x, y, bl, bh + int(bruit(x, k, g + 1) * 4), *ROCHES[roche][int(bruit(x, y, g) * 3)])
            x += bl
        y += bh
    herbe(t, cx - l // 2 - 2, 41, l + 4, g)
    for x in range(cx - l // 2, cx + l // 2, 9):
        h = 8 + int(bruit(x, 3, g) * 26)
        if bruit(x, 5, g) > .35:
            for j in range(h):
                rect(t, x + (j // 3) % 2, 45 + j, 2, 1, "#3f9f2a" if j % 4 else "#76d343")
    # arbre en gros blocs
    ax = cx - 4 + int(bruit(g, 1) * 14) - 7
    rect(t, ax, 26, 8, 16, "#8a3b22")
    rect(t, ax, 26, 2, 16, "#ab5130")
    for bx, by, bl, bh in ((-14, 12, 36, 14), (-9, 5, 26, 10), (-5, 0, 16, 7)):
        bloc(t, ax + bx, by, bl, bh, "#3b9b26", "#69cf3c", "#276f22", g)
    D[nom] = t


def sakura():
    # tronc
    t = toile(150, 120)
    def branche(x0, y0, x1, y1, e0, e1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)))
        for i in range(n + 1):
            f = i / n
            e = e0 + (e1 - e0) * f
            x, y = x0 + (x1 - x0) * f + math.sin(f * 5) * 2, y0 + (y1 - y0) * f
            e2 = int(e)
            X, Y = int(x - e / 2) // 2 * 2, int(y) // 2 * 2
            for j in range(0, e2, 2):
                q = j / max(1, e2)
                b = bruit((X + j) // 2, Y // 5, 2)
                c = "#8a5140" if q < .18 else "#6d3b36" if q < .4 + b * .2 else "#52292f" if q < .78 else "#3a1b28"
                if b > .86:
                    c = "#2f1524"
                rect(t, X + j, Y, 2, 2, c)
    branche(75, 60, 20, 8, 14, 4)
    branche(75, 58, 132, 6, 14, 4)
    branche(75, 66, 60, 0, 16, 6)
    branche(75, 66, 98, 2, 14, 5)
    branche(75, 118, 75, 50, 40, 26)
    for x1, e in ((8, 9), (28, 12), (122, 12), (144, 8)):
        branche(75, 98, x1, 119, 22, e)
    # corde sacrée et papiers
    for x in range(56, 96):
        y = 82 + int(3 * math.sin((x - 56) / 40 * math.pi))
        rect(t, x, y, 1, 5, "#f0d68a" if x % 4 < 2 else "#c79a45")
        rect(t, x, y + 4, 1, 1, "#8d6428")
    for x in (61, 73, 85):
        for i, d in enumerate((0, 2, 0)):
            rect(t, x + d, 88 + i * 3, 4, 3, "#ffffff" if i % 2 == 0 else "#ded6f5")
    D["tronc"] = t

    # feuillage : touffes de blocs de 3 pixels, claires en haut, violettes en bas, avec des lianes qui pendent
    tons = ["#fff0ff", "#ffd6fb", "#ffb8f4", "#f796ea", "#e577e0", "#cb5cd6", "#aa45c6", "#8534b0", "#62278f"]
    def touffe(nom, l, h, pend, base, g):
        n, m, p = l // 3, h // 3, pend // 3
        t = toile(l, h + pend)
        for i in range(n):
            u = (i + .5) / n * 2 - 1
            if abs(u) >= 1:
                continue
            arc = math.sqrt(1 - u * u)
            haut = int(m * (1 - arc) * .72 + bruit(i // 2, 1, g) * 2)
            bas = int(m * (.62 + .36 * arc) + bruit(i // 2, 2, g) * 2)
            li = int((bruit(i, 3, g) ** 1.6) * p * (.5 + .5 * arc)) if i % 2 or bruit(i, 8, g) > .5 else 0
            for j in range(haut, bas + li):
                v = (j - haut) / max(1, bas - haut)
                grappe = bruit(i // 3, j // 2, g + 5)
                k = base + v * 4.4 + (grappe - .5) * 2.6 + (bruit(i, j, g + 6) - .5) * 2.2 + max(0, u) * 1.0
                if j == haut:
                    k -= 1.4
                if j >= bas:
                    k = base + 4.2 + (j - bas) / max(1, li) * 1.5 + (i % 2)
                rect(t, i * 3, j * 3, 3, 3, tons[int(min(8, max(0, k)))])
                if bruit(i, j, g + 9) > .55 and k < 6:
                    rect(t, i * 3, j * 3, 2, 1, tons[int(min(8, max(0, k - 1.5)))])
        D[nom] = t
    touffe("feuilles_fond", 234, 90, 42, 2.6, 21)
    touffe("feuilles_gauche", 129, 72, 48, 1.4, 34)
    touffe("feuilles_droite", 132, 75, 48, 1.8, 47)
    touffe("feuilles_haut", 156, 84, 27, .1, 58)


def sol():
    t = toile(640, 96)
    haut = [18 - int(12 * math.exp(-((x // 8 * 8 - 320) / 130) ** 2)) + int(bruit(x // 16, 2, 5) * 5) for x in range(640)]
    v = ["#4cbf2a", "#55c930", "#43b127", "#5fd337"]
    for x in range(0, 640, 4):
        for y in range(haut[x], 96, 4):
            b = bruit(x // 8, (y + x // 5) // 6, 3)
            rect(t, x, y, 4, 4, v[int(b * 4)])
        rect(t, x, haut[x], 4, 2, "#a5ee5c")
    # marches de terrasse
    for k, y0 in enumerate((38, 62)):
        for x in range(0, 640, 6):
            y = y0 + int(5 * math.sin(x / 70 + k * 2)) // 2 * 2
            if bruit(x // 48, k, 8) > .25:
                rect(t, x, y, 6, 2, "#9be953")
                rect(t, x, y + 2, 6, 5, "#8a83a6" if bruit(x // 6, k) > .4 else "#736b92")
                rect(t, x, y + 6, 6, 1, "#4b4469")
                rect(t, x, y + 7, 6, 2, "#2f8a22")
    # chemin vers l'arbre
    for y in range(8, 96, 4):
        l = 14 + (y - 8) * .62
        cx = 320 + math.sin(y / 22) * 9
        for i in range(0, int(l), 4):
            b = bruit(i // 4, y // 4, 6)
            rect(t, int(cx - l / 2) // 2 * 2 + i, y, 4, 4, ["#d79a63", "#c98852", "#e0aa74", "#bd7b48"][int(b * 4)])
        rect(t, int(cx - l / 2) // 2 * 2 - 2, y, 2, 4, "#8f5636")
        rect(t, int(cx - l / 2) // 2 * 2 + int(l) // 4 * 4 + 4, y, 2, 4, "#8f5636")
    # fleurs et touffes
    for i in range(150):
        x, y = int(bruit(i, 1, 70) * 636), 16 + int(bruit(i, 2, 70) * 76)
        if abs(x - 320) < 22 + y * .4:
            continue
        c = ["#ff9ff0", "#ffffff", "#ffd84d", "#ff5a5a", "#b06bff"][i % 5]
        rect(t, x, y + 1, 1, 3, "#2f8a22")
        rect(t, x - 1, y, 3, 1, c)
        rect(t, x, y - 1, 1, 3, c)
        rect(t, x, y, 1, 1, "#fff2a8")
    D["sol"] = t


def objets():
    # torii
    t = toile(96, 78)
    for x in (16, 72):
        rect(t, x, 14, 9, 62, "#d92b2b")
        rect(t, x, 14, 2, 62, "#ff5f4a")
        rect(t, x + 7, 14, 2, 62, "#97162a")
        rect(t, x - 2, 68, 13, 10, "#2a1f45")
        rect(t, x - 2, 68, 13, 2, "#4a3b70")
    rect(t, 8, 28, 80, 7, "#d92b2b"); rect(t, 8, 28, 80, 2, "#ff5f4a"); rect(t, 8, 33, 80, 2, "#97162a")
    for x in range(96):
        d = int((abs(x - 47.5) / 47.5) ** 2.4 * 7)
        rect(t, x, 10 - d, 1, 9, "#2a1f45"); rect(t, x, 10 - d, 1, 2, "#5a4a86"); rect(t, x, 17 - d, 1, 3, "#c22230")
    for x in (0, 92):
        rect(t, x, 2, 4, 9, "#ffd257"); rect(t, x, 9, 4, 2, "#c98a2a")
    rect(t, 42, 18, 12, 12, "#ffd257"); rect(t, 43, 19, 10, 10, "#2a1f45")
    for dx, dy in ((4, 1), (1, 4), (7, 4), (2, 7), (6, 7)):
        rect(t, 43 + dx, 19 + dy, 2, 2, "#ff9ff0")
    rect(t, 47, 23, 2, 2, "#ffe58a")
    D["torii"] = contour(t)

    # lanterne de pierre et lampion
    t = toile(16, 34)
    rect(t, 6, 0, 4, 3, "#ffd257"); rect(t, 1, 4, 14, 3, "#2a1f45"); rect(t, 3, 3, 10, 2, "#4a3b70"); rect(t, 0, 6, 16, 2, "#2a1f45")
    rect(t, 3, 8, 10, 9, "#ffe07a"); rect(t, 5, 9, 6, 7, "#fff6c9"); rect(t, 3, 8, 1, 9, "#2a1f45"); rect(t, 12, 8, 1, 9, "#2a1f45"); rect(t, 7, 8, 2, 9, "#c98a2a")
    rect(t, 2, 17, 12, 3, "#8d86a8"); rect(t, 2, 17, 12, 1, "#bcb6d2"); rect(t, 6, 20, 4, 9, "#7f789c"); rect(t, 6, 20, 1, 9, "#aea8c6"); rect(t, 2, 29, 12, 5, "#645c82"); rect(t, 2, 29, 12, 1, "#aea8c6")
    D["lanterne"] = contour(t)
    t = toile(14, 26)
    rect(t, 6, 0, 2, 4, "#c98a2a"); rect(t, 3, 4, 8, 2, "#2a1f45")
    rect(t, 1, 7, 12, 10, "#e8362f"); rect(t, 2, 6, 10, 12, "#e8362f"); rect(t, 4, 6, 5, 12, "#ff6a48"); rect(t, 5, 7, 3, 10, "#ffb35c")
    for y in (9, 12, 15):
        rect(t, 1, y, 12, 1, "#b01f30")
    rect(t, 3, 18, 8, 2, "#2a1f45"); rect(t, 6, 20, 2, 5, "#ffd257")
    D["lampion"] = contour(t)

    # petits arbres ronds
    for nom, p, g in (("arbre_rose", ["#ffd6fb", "#ffa6f0", "#e577e0", "#a845c4"], 4), ("arbre_orange", ["#ffb458", "#f07a2c", "#c84f22", "#8c2f22"], 9)):
        t = toile(48, 56)
        rect(t, 21, 32, 7, 24, "#5e3030"); rect(t, 21, 32, 2, 24, "#8a4a3c"); rect(t, 18, 53, 13, 3, "#45222a")
        for cx, cy, r in ((14, 24, 12), (34, 24, 12), (24, 14, 14), (24, 28, 12)):
            for y in range(-r, r, 2):
                for x in range(-r, r, 2):
                    if x * x + y * y < r * r:
                        k = 1.4 + (y + x * .4) / r * 1.5 + (bruit(cx + x, cy + y, g) - .5) * 1.6
                        rect(t, cx + x, cy + y, 2, 2, p[int(min(3, max(0, k)))])
        D[nom] = contour(t, "#3a1b3c")

    # nuages, soleil, lune, étoile, halo
    t = toile(64, 16)
    for x, y, l, h in ((8, 6, 48, 6), (0, 9, 60, 5), (18, 1, 22, 8), (40, 4, 14, 6)):
        rect(t, x, y, l, h, "#fbeaff")
    for x, y, l, h in ((0, 12, 60, 2), (8, 14, 40, 1)):
        rect(t, x, y, l, h, "#d9a8f2")
    D["nuage"] = t
    for nom, c in (("soleil", ("#fff6c0", "#ffd84d", "#ff9d3c")), ("lune", ("#ffffff", "#e6dcff", "#b69fe8"))):
        t = toile(40, 40)
        for y in range(0, 40, 2):
            for x in range(0, 40, 2):
                r = math.hypot(x - 19, y - 19)
                if r < 15:
                    rect(t, x, y, 2, 2, c[0] if r + (x + y) * .16 < 13 else c[1] if r + (x + y) * .12 < 18 else c[2])
        if nom == "lune":
            for x, y, r in ((14, 12, 4), (22, 20, 6), (12, 22, 4), (24, 10, 2)):
                rect(t, x, y, r, r, c[2]); rect(t, x + 1, y + 1, max(1, r - 1), max(1, r - 1), "#cdbcf0")
        D[nom] = t
    for nom, coul in (("halo", (255, 240, 200)), ("halo_rose", (255, 150, 240))):
        t = toile(96, 96)
        for y in range(0, 96, 4):
            for x in range(0, 96, 4):
                r = math.hypot(x - 46, y - 46) / 48
                if r < 1:
                    t[y:y + 4, x:x + 4] = (*coul, int((1 - r) * 5) * 22)
        D[nom] = t
    for i, L in enumerate((1, 3, 5)):
        t = toile(11, 11)
        rect(t, 5 - L, 5, 2 * L + 1, 1, "#ffc4ff"); rect(t, 5, 5 - L, 1, 2 * L + 1, "#ffc4ff"); rect(t, 5 - L // 2, 5, 2 * (L // 2) + 1, 1, "#ffffff"); rect(t, 5, 5 - L // 2, 1, 2 * (L // 2) + 1, "#ffffff")
        D[f"etoile_{i}"] = t

    # anneaux d'étoiles filantes dans le ciel
    t = toile(640, 130)
    yy, xx = np.mgrid[0:130, 0:640]
    for r, e, a in ((150, 1, 150), (176, 1, 90), (200, 5, 120), (201, 2, 230), (236, 1, 130), (262, 2, 70), (296, 8, 46), (300, 2, 150), (330, 1, 80)):
        d = np.abs(np.hypot((xx - 360) / 2.1, yy + 130) - r)
        ang = np.arctan2(yy + 130, (xx - 360) / 2.1)
        f = np.clip(np.sin(ang * 2.2 + r) * .6 + .7, .15, 1)
        al = (np.where(d < e, a, 0) * f // 24 * 24).astype(np.uint8)
        m = al > t[..., 3]
        t[m] = np.concatenate([np.full((m.sum(), 1), 255), np.full((m.sum(), 1), 190 if a < 200 else 235), np.full((m.sum(), 1), 255), al[m][:, None]], 1)
    D["anneaux"] = t

    # rayons de victoire
    t = toile(240, 240)
    yy, xx = np.mgrid[0:240, 0:240]
    for i in range(2):
        t = toile(240, 240)
        X, Y = xx // 3 * 3 - 119, yy // 3 * 3 - 119
        r, an = np.hypot(X, Y), np.arctan2(Y, X) + i * math.pi / 16
        m = (np.sin(an * 8) > .25) & (r < 118) & (r > 8)
        t[m] = (255, 226, 120, 0)
        t[..., 3] = np.where(m, ((1 - r / 118) * 6).astype(int) * 26 + 14, 0)
        D[f"rayons_{i}"] = t


# ------------------------------------------------------------------ pétales, feuilles, étincelles
def particules():
    P = {
        "petale_0": ["..11.", ".1221", "12231", "1233.", ".11.."], "petale_1": [".....", "11111", "12223", ".1333", "....."],
        "petale_2": [".11..", "1221.", "12321", ".1331", "..11."], "petale_3": ["..1..", ".121.", ".123.", ".123.", "..3.."],
        "feuille_0": ["...44", ".4445", "44545", "4545.", "55..."], "feuille_1": [".....", "44444", "45555", ".444.", "....."],
        "cendre_0": ["66.", "676", ".66"], "cendre_1": [".6.", "667", ".7."],
        "braise_0": [".8.", "898", ".8."], "braise_1": ["...", ".9.", "..."],
        "luciole_0": [".a.", "aba", ".a."], "luciole_1": ["...", ".b.", "..."],
    }
    C = {"1": "#ffd9fb", "2": "#ffa9f1", "3": "#e06fd8", "4": "#7fd43f", "5": "#3f9f2a", "6": "#8a8398", "7": "#544d63", "8": "#ff7a2e", "9": "#ffe07a", "a": "#d8ff5a", "b": "#ffffd0"}
    for n, l in P.items():
        t = toile(len(l[0]), len(l))
        for y, r in enumerate(l):
            for x, c in enumerate(r):
                if c != ".":
                    rect(t, x, y, 1, 1, C[c])
        D[n] = t


# ------------------------------------------------------------------ objets du sac, 18 x 18 avec contour
def objet(nom, f):
    im = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(im)
    f(d)
    D["obj_" + nom] = contour(np.array(im))


def sac():
    def bois(d):
        for x, y in ((1, 8), (5, 3)):
            d.rectangle((x + 2, y, x + 9, y + 5), "#9a5a35"); d.rectangle((x + 2, y, x + 9, y + 1), "#c07a48"); d.rectangle((x + 2, y + 5, x + 9, y + 5), "#663620")
            d.rectangle((x, y, x + 2, y + 5), "#f0c88a"); d.rectangle((x + 1, y + 2, x + 1, y + 3), "#b57a45"); d.line((x + 5, y + 3, x + 7, y + 3), "#7a4428")
    def pierre(d):
        d.polygon([(2, 13), (1, 8), (5, 3), (11, 2), (15, 7), (14, 13)], "#8d86a8"); d.polygon([(5, 4), (10, 3), (8, 8), (3, 8)], "#bcb6d2"); d.polygon([(9, 9), (14, 7), (13, 13), (8, 13)], "#645c82"); d.point([(6, 11), (4, 10), (11, 5)], "#5a5277")
    def feuille(d):
        d.polygon([(2, 13), (3, 6), (9, 1), (14, 1), (14, 7), (9, 12)], "#55c02f"); d.polygon([(3, 8), (9, 2), (13, 2)], "#93e54e"); d.line((1, 15, 12, 4), "#2f7d24"); d.line((6, 10, 10, 10), "#2f7d24"); d.line((5, 6, 5, 10), "#2f7d24")
    def corde(d):
        d.ellipse((1, 2, 14, 13), "#d9a85c"); d.ellipse((3, 3, 12, 9), "#f0cd86"); d.ellipse((5, 5, 10, 8), "#6d4526")
        for x in range(2, 14, 3):
            d.line((x, 10, x + 1, 12), "#a3713a")
        d.line((12, 12, 15, 15), "#d9a85c")
    def carapace(d):
        d.ellipse((2, 1, 13, 14), "#1f9c8a"); d.polygon([(3, 6), (6, 2), (7, 2), (7, 13), (4, 11)], "#4fd6b4"); d.line((8, 2, 8, 14), "#0f5a5c"); d.point([(5, 6), (5, 9), (11, 6), (11, 10)], "#ffd257"); d.line((3, 4, 12, 4), "#0f5a5c")
    def dard(d):
        d.polygon([(1, 14), (4, 6), (13, 1), (14, 2), (9, 11)], "#ffc83d"); d.polygon([(3, 12), (5, 7), (12, 2)], "#fff0a0"); d.line((4, 6, 8, 11), "#3a2430", 2); d.line((7, 4, 11, 8), "#3a2430"); d.point((14, 1), "#ffffff")
    def aile(d):
        d.polygon([(1, 14), (2, 6), (8, 1), (14, 1), (13, 7), (7, 12)], "#b9a4ff"); d.polygon([(3, 7), (8, 2), (12, 2), (7, 7)], "#e9e1ff"); d.line((1, 14, 12, 3), "#7a5fe0"); d.line((5, 10, 5, 5), "#7a5fe0"); d.line((5, 10, 11, 8), "#7a5fe0")
    def lueur(d):
        d.ellipse((3, 3, 12, 13), "#ffe04a"); d.ellipse((5, 5, 10, 10), "#fffbd0"); d.rectangle((5, 1, 10, 3), "#5a3c78"); d.rectangle((4, 13, 11, 14), "#5a3c78"); d.line((3, 7, 3, 10), "#d8952a"); d.point([(1, 4), (14, 6), (13, 12)], "#ffe04a")
    def planche(d):
        for i, y in enumerate((2, 6, 10)):
            d.rectangle((1 + i, y, 13 + i, y + 3), ["#d9975a", "#c98549", "#dfa268"][i]); d.line((1 + i, y, 13 + i, y), "#f2c48a"); d.line((1 + i, y + 3, 13 + i, y + 3), "#8a5230"); d.point([(3 + i, y + 2), (12 + i, y + 2)], "#5a3324")
    def taillee(d):
        d.rectangle((1, 7, 7, 13), "#9992b3"); d.rectangle((8, 7, 14, 13), "#8d86a8"); d.rectangle((4, 1, 11, 6), "#a9a3c2")
        for x, y, l in ((1, 7, 6), (8, 7, 6), (4, 1, 7)):
            d.line((x, y, x + l, y), "#d6d1e8"); d.line((x + l, y + 1, x + l, y + (6 if y > 5 else 5)), "#5a5277")
        d.line((1, 13, 14, 13), "#5a5277"); d.line((5, 2, 8, 2), "#6fc945")
    def toile_(d):
        d.polygon([(1, 4), (8, 1), (15, 4), (15, 11), (8, 15), (1, 11)], "#e577e0"); d.polygon([(1, 4), (8, 1), (15, 4), (8, 7)], "#ffd6fb"); d.polygon([(8, 7), (15, 4), (15, 11), (8, 15)], "#b34bc9"); d.line((3, 7, 6, 9), "#ffb8f4"); d.point([(8, 3), (7, 4), (9, 4), (8, 5)], "#ff8ae8")
    def essence(d):
        d.rectangle((6, 1, 9, 3), "#c98a2a"); d.polygon([(6, 4), (9, 4), (13, 9), (13, 13), (11, 15), (4, 15), (2, 13), (2, 9)], "#d9c8ff"); d.polygon([(3, 9), (12, 9), (12, 13), (10, 14), (5, 14), (3, 12)], "#ff7ae0"); d.line((4, 10, 8, 10), "#ffd6fb"); d.line((4, 8, 4, 12), "#ffffff")
    for n, f in dict(bois=bois, pierre=pierre, feuille=feuille, corde=corde, carapace=carapace, dard=dard, aile=aile, lueur=lueur, planche=planche, pierretaillee=taillee, toile=toile_, essence=essence).items():
        objet(n, f)

    # icônes des boutons, 16 x 16
    B, S, O, N = "#fff4ff", "#ffd257", "#e8362f", "#5a4a86"
    def i_sac(d):
        d.rectangle((3, 5, 12, 14), "#b5643a"); d.rectangle((2, 7, 13, 13), "#b5643a"); d.rectangle((3, 5, 12, 6), "#d9864f"); d.arc((5, 0, 10, 8), 180, 360, S); d.rectangle((4, 9, 11, 13), "#8a4528"); d.rectangle((6, 8, 9, 10), S)
    def i_marteau(d):
        d.rectangle((2, 2, 12, 6), "#a9a3c2"); d.line((2, 2, 12, 2), "#e4e0f2"); d.rectangle((11, 3, 13, 5), "#7f789c"); d.rectangle((6, 7, 8, 15), "#b5643a"); d.line((6, 7, 6, 15), "#d9864f")
    def i_mur(d):
        for y, o in ((3, 0), (7, 3), (11, 0)):
            for x in range(-3 + o, 15, 6):
                d.rectangle((max(1, x), y, min(14, x + 4), y + 2), "#d2573c"); d.line((max(1, x), y, min(14, x + 4), y), "#ff8a5c")
    def i_trou(d):
        d.ellipse((0, 7, 15, 15), "#8d86a8"); d.ellipse((2, 8, 13, 14), "#3a1b58"); d.ellipse((4, 10, 11, 14), "#ff7ae0"); d.polygon([(5, 1), (10, 1), (10, 4), (12, 4), (7.5, 8), (3, 4), (5, 4)], S)
    def i_insecte(d):
        d.ellipse((4, 5, 11, 14), "#7a3fd0"); d.ellipse((5, 1, 10, 6), "#4a2a80"); d.line((7, 6, 7, 14), "#3a1b58"); d.point([(6, 3), (9, 3)], "#ff5a5a")
        for y in (7, 10, 13):
            d.line((1, y - 1, 3, y), "#4a2a80"); d.line((12, y, 14, y - 1), "#4a2a80")
        d.line((5, 1, 3, 0), "#4a2a80"); d.line((10, 1, 12, 0), "#4a2a80")
    def i_rouage(d):
        d.ellipse((3, 3, 12, 12), "#c9c2ee")
        for a, b in ((6, 0), (6, 13), (0, 6), (13, 6)):
            d.rectangle((a, b, a + (3 if a == 6 else 2), b + (3 if b == 6 else 2)), "#c9c2ee")
        for a, b in ((2, 2), (11, 2), (2, 11), (11, 11)):
            d.rectangle((a, b, a + 2, b + 2), "#a79fd0")
        d.ellipse((6, 6, 9, 9), "#3a2b5e")
    def i_epee(d):
        d.line((13, 1, 6, 8), "#f4f1ff", 3); d.line((14, 2, 7, 9), "#b9a4ff"); d.line((3, 7, 8, 12), S, 2); d.line((4, 11, 1, 14), "#b5643a", 2)
    def i_joueur(d):
        d.rectangle((4, 1, 11, 7), "#f2c49a"); d.rectangle((3, 0, 12, 3), "#5a3030"); d.point([(6, 5), (9, 5)], "#2a1f45"); d.rectangle((3, 8, 12, 15), "#7a5fe0"); d.rectangle((3, 8, 12, 9), "#a48dff"); d.rectangle((7, 8, 8, 12), S)
    def i_croix(d):
        d.line((3, 3, 12, 12), B, 3); d.line((12, 3, 3, 12), B, 3)
    def i_coche(d):
        d.line((2, 8, 6, 12), "#b8ff7a", 3); d.line((6, 12, 13, 3), "#b8ff7a", 3)
    def i_couronne(d):
        d.polygon([(1, 13), (1, 4), (5, 8), (8, 2), (11, 8), (14, 4), (14, 13)], S); d.rectangle((1, 12, 14, 14), "#e89a2c"); d.rectangle((7, 9, 8, 10), O)
    def i_coeur(d):
        d.ellipse((1, 2, 8, 9), "#ff5a8a"); d.ellipse((7, 2, 14, 9), "#ff5a8a"); d.polygon([(1, 7), (14, 7), (8, 14), (7, 14)], "#ff5a8a"); d.rectangle((3, 4, 5, 5), "#ffd6e6")
    def i_tourner(d):
        d.arc((2, 2, 13, 13), 40, 320, S, 2); d.polygon([(10, 1), (15, 5), (10, 7)], S)
    def i_porte(d):
        d.rectangle((3, 1, 12, 15), "#8a4528"); d.rectangle((4, 2, 11, 15), "#c07a48"); d.line((7, 2, 7, 15), "#8a4528"); d.rectangle((9, 8, 10, 9), S)
    def i_fleche(d):
        d.polygon([(4, 2), (12, 7.5), (4, 13)], S); d.line((4, 2, 11, 7), "#fff0a0")
    for n, f in dict(sac=i_sac, marteau=i_marteau, mur=i_mur, trou=i_trou, insecte=i_insecte, rouage=i_rouage, epee=i_epee, joueur=i_joueur, croix=i_croix, coche=i_coche, couronne=i_couronne, coeur=i_coeur, tourner=i_tourner, porte=i_porte, fleche=i_fleche).items():
        im = Image.new("RGBA", (16, 16)); f(ImageDraw.Draw(im)); D["ic_" + n] = contour(np.array(im))
    D["ic_flecheg"] = D["ic_fleche"][:, ::-1].copy()


# ------------------------------------------------------------------ personnages (attente du groupe)
def personnages():
    habits = [("#7a5fe0", "#a48dff", "#5a3030"), ("#e8362f", "#ff7a5c", "#2a1f45"), ("#2f9f6a", "#5fd894", "#c98a2a"),
              ("#f08a2c", "#ffc05c", "#7a2f2f"), ("#e577c0", "#ffb8e8", "#f2e6ff"), ("#3f8fe0", "#7ac4ff", "#1f1430")]
    for i, (h, hc, ch) in enumerate(habits):
        for f in (0, 1):
            t = toile(20, 30)
            o = f                                                   # le corps descend d'un pixel en respirant
            rect(t, 6, 22, 4, 7, "#3a2b5e"); rect(t, 11, 22, 4, 7, "#3a2b5e"); rect(t, 6, 27, 4, 2, "#5a3030"); rect(t, 11, 27, 4, 2, "#5a3030")
            rect(t, 5, 13 + o, 11, 10 - o, h); rect(t, 5, 13 + o, 11, 1, hc); rect(t, 9, 13 + o, 3, 6, hc); rect(t, 5, 19, 11, 2, "#ffd257")
            rect(t, 2, 14 + o, 3, 7, h); rect(t, 16, 14 + o, 3, 7, h); rect(t, 2, 20 + o, 3, 2, "#f2c49a"); rect(t, 16, 20 + o, 3, 2, "#f2c49a")
            rect(t, 4, 3 + o, 13, 10, "#f2c49a"); rect(t, 4, 12 + o, 13, 1, "#d49a70")
            rect(t, 3, 1 + o, 15, 4, ch); rect(t, 3, 4 + o, 2, 5, ch); rect(t, 16, 4 + o, 2, 5, ch)
            rect(t, 7, 7 + o, 2, 3, "#2a1f45"); rect(t, 12, 7 + o, 2, 3, "#2a1f45"); rect(t, 7, 7 + o, 1, 1, "#ffffff"); rect(t, 12, 7 + o, 1, 1, "#ffffff")
            rect(t, 5, 10 + o, 2, 1, "#ff9a9a"); rect(t, 14, 10 + o, 2, 1, "#ff9a9a")
            if i % 2 == 0:
                rect(t, 14, 1 + o, 3, 3, "#ff9ff0"); rect(t, 15, 2 + o, 1, 1, "#ffe58a")
            D[f"perso_{i}_{f}"] = contour(t)
    t = D["perso_0_0"].copy()
    m = (t[..., 3] > 0)
    t[m] = hexa("#4a3b78")
    D["perso_vide"] = t


# ------------------------------------------------------------------ cadres
def cadres():
    # toit de temple : bouts et milieu répétable
    H = 22
    l = 30
    t = toile(l, H)
    for x in range(l):
        k = max(0, 1 - x / 24)
        haut = int(9 - 7 * k ** 2)
        bas = int(18 - 7 * k ** 2)
        for y in range(haut, bas):
            rect(t, x, y, 1, 1, "#2a1f45" if (x % 5) else "#1a1230")
        rect(t, x, haut, 1, 2, "#6a59a0"); rect(t, x, bas - 2, 1, 1, "#4a3b78"); rect(t, x, bas, 1, 2, "#ffd257"); rect(t, x, bas + 2, 1, 1, "#b06a22")
    rect(t, 0, 0, 4, 9, "#ffd257"); rect(t, 0, 0, 1, 9, "#fff0a0"); rect(t, 3, 2, 1, 7, "#c98a2a")
    D["toit_g"] = t
    D["toit_d"] = t[:, ::-1].copy()
    t = toile(10, H)
    for x in range(10):
        rect(t, x, 9, 1, 9, "#2a1f45" if x % 5 else "#1a1230"); rect(t, x, 9, 1, 2, "#6a59a0"); rect(t, x, 16, 1, 1, "#4a3b78"); rect(t, x, 18, 1, 2, "#ffd257"); rect(t, x, 20, 1, 1, "#b06a22")
    D["toit_m"] = t
    t = toile(34, 22)
    rect(t, 5, 2, 24, 18, "#ffd257"); rect(t, 2, 5, 30, 12, "#ffd257"); rect(t, 6, 3, 22, 16, "#c22230"); rect(t, 3, 6, 28, 10, "#c22230"); rect(t, 6, 3, 22, 1, "#ff6a5a")
    coller(t, fleur(7), 10, 3)
    D["ecusson"] = contour(t)
    # coin doré avec fleur
    t = toile(13, 13)
    for i in range(12):
        rect(t, i, 0, 1, 2, "#ffd257"); rect(t, 0, i, 2, 1, "#ffd257")
    rect(t, 0, 0, 12, 1, "#fff0a0"); rect(t, 0, 0, 1, 12, "#fff0a0"); rect(t, 11, 0, 2, 3, "#e89a2c"); rect(t, 0, 11, 3, 2, "#e89a2c")
    coller(t, fleur(4), 3, 3)
    D["coin_hg"], D["coin_hd"], D["coin_bg"], D["coin_bd"] = t, t[:, ::-1].copy(), t[::-1].copy(), t[::-1, ::-1].copy()
    D["fleur"] = contour(fleur(7))
    D["fleur_petite"] = fleur(4)
    # curseur en forme de grue pour les réglages : une petite fleur dorée suffit


def fleur(r):
    n = 2 * r + 1
    t = toile(n, n)
    for y in range(n):
        for x in range(n):
            dx, dy = x - r, y - r
            d, a = math.hypot(dx, dy) / r, math.atan2(dy, dx) + math.pi / 2
            p = .52 + .5 * abs(math.cos(a * 2.5)) - .12 * (abs(math.cos(a * 2.5)) > .985)
            if d <= p:
                rect(t, x, y, 1, 1, "#ffe58a" if d < .24 else "#ff8ae8" if d < .42 else "#ffb8f4" if d < .74 else "#ffe3fd")
    return t


# ------------------------------------------------------------------ logo
def lettre(c, z, haut, bas, fonte):
    im = Image.new("L", (12, 12)); ImageDraw.Draw(im).text((2, 2), c, font=fonte, fill=255)
    a = np.array(im) > 127
    ys, xs = np.where(a)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    # on double en lissant les diagonales (scale2x)
    k = 1
    while k < z:
        p = np.pad(a, 1)
        h, l = a.shape
        E, B, D_, F, H = p[1:-1, 1:-1], p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 2:], p[2:, 1:-1]
        s = np.zeros((h * 2, l * 2), bool)
        s[::2, ::2] = np.where((D_ == B) & (B != F) & (D_ != H), D_, E)
        s[::2, 1::2] = np.where((B == F) & (B != D_) & (F != H), F, E)
        s[1::2, ::2] = np.where((D_ == H) & (D_ != B) & (H != F), D_, E)
        s[1::2, 1::2] = np.where((H == F) & (D_ != H) & (B != F), F, E)
        a, k = s, k * 2
    h, l = a.shape
    t = toile(l, h)
    c0, c1 = np.array(hexa(haut)[:3], float), np.array(hexa(bas)[:3], float)
    for y in range(h):
        f = (y // max(1, z // 2) * max(1, z // 2)) / h
        t[y, a[y]] = (*(c0 + (c1 - c0) * f).astype(int), 255)
    p = np.pad(a, 1)
    t[a & ~p[:-2, 1:-1]] = hexa("#ffffff")
    t[a & ~p[2:, 1:-1]] = hexa(bas)
    return t


def habiller(t, z):
    """Contour doré, contour sombre et épaisseur sous la lettre."""
    e = max(2, z)
    o = contour(t, "#ffd257", True)
    o = contour(o, "#5a1450", True)
    h, l = o.shape[:2]
    s = toile(l, h + e)
    omb = o.copy(); omb[omb[..., 3] > 0] = hexa("#2a0f38")
    for i in range(e, 0, -1):
        coller(s, omb, 0, i)
    coller(s, o, 0, 0)
    return s


def logo():
    fonte = ImageFont.truetype(str(ICI / "PressStart2P.woff"), 8)
    for c in sorted(set("GUARDTHE")):
        D["logo1_" + c] = habiller(lettre(c, 2, "#fff6d8", "#ffb347", fonte), 2)
    for c in sorted(set("BLSM")):
        D["logo2_" + c] = habiller(lettre(c, 4, "#ffeaff", "#e052cf", fonte), 4)
    g = fleur(15)
    D["logo2_O"] = habiller(g, 4)
    # grands titres de fin et d'annonce, une lettre à la fois
    for c in sorted(set("VICTOIREDFAITENUITJOURBOSS0123456789")):
        D["titre_" + c] = habiller(lettre(c, 2, "#ffffff", "#ffb0f0", fonte), 2)
    # É : un vrai E majuscule avec un accent au-dessus
    e = lettre("E", 2, "#ffffff", "#ffb0f0", fonte)
    t = toile(e.shape[1], e.shape[0] + 6)
    coller(t, e, 0, 6)
    rect(t, 7, 0, 4, 2, "#ffffff"); rect(t, 5, 2, 4, 2, "#ffe0fa")
    D["titre_É"] = habiller(t, 2)


def divers():
    # petit sakura pour la vie de l'arbre, 32 x 32
    im = toile(284, 236)
    for n, x, y in (("feuilles_fond", 25, 14), ("tronc", 67, 80), ("feuilles_gauche", 2, 42), ("feuilles_droite", 138, 40), ("feuilles_haut", 64, 0)):
        coller(im, D[n], x, y)
    p = Image.fromarray(im[:204]).resize((32, 32), Image.BOX)
    D["mini_sakura"] = net(np.array(p))
    # le trou des racines et son onde
    t = toile(112, 56)
    for y in range(0, 56, 2):
        for x in range(0, 112, 2):
            r = math.hypot((x - 55) / 55, (y - 27) / 27)
            b = bruit(x // 6, y // 4, 31)
            if r < 1:
                c = ("#aea8c6" if b > .6 else "#8d86a8" if b > .3 else "#645c82") if r > .74 else "#3a1b58" if r > .62 else "#5a2290" if r > .46 else "#8f35c0" if r > .28 else "#d95cf0"
                if r > .74 and y > 34 and b < .55:
                    c = "#4b4469"
                rect(t, x, y, 2, 2, c)
    for i in range(9):
        a = i / 9 * math.tau + .3
        x0, y0 = 55 + 53 * math.cos(a), 27 + 25 * math.sin(a)
        for k in range(12):
            rect(t, int(x0 - math.cos(a) * k * 1.6 + math.sin(k) * 1.2) // 2 * 2, int(y0 - math.sin(a) * k * .8) // 2 * 2, 4 if k < 6 else 2, 2, "#6d3b36" if k % 3 else "#8a5140")
    D["trou"] = contour(t)
    t = toile(72, 28)
    for y in range(28):
        for x in range(72):
            r = math.hypot((x - 35.5) / 36, (y - 13.5) / 14)
            if .82 < r < 1:
                rect(t, x, y, 1, 1, "#ffc4ff")
    D["trou_onde"] = t


def tout():
    for f in (montagnes, falaises, sakura, sol, objets, particules, sac, personnages, cadres, logo, divers):
        f()
    ile("ile_1", 84, 5)
    ile("ile_2", 60, 13)
    # versions mortes du décor
    for n in ("montagnes", "falaises", "tronc", "feuilles_fond", "feuilles_gauche", "feuilles_droite", "feuilles_haut", "sol", "torii", "ile_1", "ile_2", "arbre_rose", "arbre_orange", "mini_sakura"):
        D[n + "_mort"] = gris(D[n])
    # icônes de l'arsenal (rendus Blender réduits à 32 pixels) et insectes animés
    for p in sorted((RACINE / "arsenal" / "icones").glob("*.png")) or sorted((ICI.parent / "sprites" / "arsenal").glob("*.png")):
        im = Image.open(p).convert("RGBA").resize((32, 32), Image.BOX)
        D["ars_" + p.stem] = net(np.array(im))
    for p in sorted((ICI.parent / "sprites" / "insectes").glob("*.png")):
        D["ins_" + p.stem] = net(np.array(Image.open(p).convert("RGBA").resize((48, 48), Image.BOX)))
    # les insectes qui marchent ont les pattes au bas de l'image, au même niveau sur les 6 poses
    volants = ("Frelon", "Luciole", "Phalene", "Libellule", "Moustique", "Reine")
    for n in sorted({c[4:-2] for c in D if c.startswith("ins_") and not c[4:].startswith(volants)}):
        poses = [D[f"ins_{n}_{i}"] for i in range(6)]
        vide = min(47 - np.where(t[..., 3].any(1))[0].max() for t in poses)
        for i, t in enumerate(poses):
            D[f"ins_{n}_{i}"] = np.roll(t, vide, 0)
    return D


def net(t):
    """Bords francs et couleurs réduites, pour que les rendus 3D deviennent du vrai pixel art."""
    m = t[..., 3] >= 110
    f = t[..., :3].astype(np.float32)
    f = np.clip((f - 110) * 1.1 + 122, 0, 255) // 17 * 17
    s = np.zeros_like(t)
    s[m] = np.concatenate([f[m], np.full((m.sum(), 1), 255)], 1)
    return s
