"""Le soleil et la lune des bandeaux du jour et de la nuit. Ils regardent vers +Y."""
import math

import compagnons  # noqa: F401
from especes import Insecte
from voxel import bruit


def _visage(m, z, sombre, joue, dort=False):
    if dort:
        m.tige("Corps", [(2.4, 6.4, z + 1.2), (4, 6.6, z + .4), (5.6, 5.8, z + 1.2)], .75, sombre)
    else:
        m.bulle("Corps", (3.6, 6.4, z + 1.4), (1.5, 1.4, 2.2), sombre)
        m.boite("Corps", (3.6, 7, z + 2), (5, 8.4, z + 3.4), "blanc")
    m.bulle("Corps", (6, 5.2, z - 1.6), (1.4, 1.4, 1), joue)
    m.tige("Corps", [(0, 7.4, z - 2.4), (1.6, 7.2, z - 1.8), (2.4, 7, z - .8)], .75, sombre)


def soleil():
    m = Insecte({"or": "#ffc53d", "or2": "#ffe07a", "or3": "#ff9d3c", "joue": "#ff7f5c", "sombre": "#6b2a1c", "blanc": "#ffffff"}, .3)
    Z = 16
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Rayons", "Racine", (0, 0, Z))
    m.bulle("Corps", (0, 0, Z), (9, 7, 9), lambda x, y, z: "or3" if math.hypot(x, z - Z) > 7.6 else ("or2" if z > Z + 3 or bruit(x, y, z, 2) > .85 else "or"), exposant=2.1)
    _visage(m, Z, "sombre", "joue")
    m.finir()
    for i in range(16):
        a = i * math.tau / 16
        s, c = math.sin(a), math.cos(a)
        long = 15.6 if i % 2 == 0 else 12.8
        m.tige("Rayons", [(s * 10, 0, Z + c * 10), (s * long, 0, Z + c * long)], [2.1, .8] if i % 2 == 0 else [1.3, .7],
               lambda x, y, z: "or2" if math.hypot(x, z - Z) > 13 else ("or3" if i % 2 else "or"), ecraser=False)
    return m


def lune():
    m = Insecte({"clair": "#f4ecff", "gris": "#cdbff0", "gris2": "#a596dc", "joue": "#ff9fe0", "sombre": "#3a2468", "blanc": "#ffffff",
                 "bonnet": "#6a35c4", "bonnet2": "#4a1f8a", "or": "#ffe07a"}, .3)
    Z = 14
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Rayons", "Racine", (0, 0, Z))
    trous = [((-4.4, 3.6), 1.9), ((5.4, 5.4), 1.4), ((-6, -3.6), 1.4), ((1.4, -6.4), 1.6)]
    m.bulle("Corps", (0, 0, Z), (9.4, 7.4, 9.4), "clair", exposant=2.1)
    _visage(m, Z, "sombre", "joue", True)
    m.finir()
    for (x, z), r in trous:
        m.peindre(lambda a, b, c, x=x, z=z, r=r: math.hypot(a - x, c - Z - z) < r and b > 0, "gris", "Corps")
    m.peindre(lambda x, y, z: math.hypot(x, z - Z) > 8 or y < -3, "gris2", "Corps")
    # un bonnet de nuit de travers
    m.remplir("Corps", (0, 0, Z + 8), (9, 7.6, 3), lambda x, y, z: Z + 5.6 < z < Z + 8 and (x / 8.6) ** 2 + (y / 7.4) ** 2 < 1, "or")
    m.tige("Corps", [(0, 0, Z + 8), (3, 0, Z + 13), (10, 0, Z + 14), (13, 0, Z + 10)], [6.6, 4.4, 2.4, 1.2], lambda x, y, z: "bonnet2" if int(x - z + 60) % 5 == 0 else "bonnet")
    m.bulle("Corps", (13.4, 0, Z + 8.4), (2, 2, 2), "or")
    for i in range(8):       # de petites étoiles autour
        a = i * math.tau / 8 + .3
        x, z = math.sin(a) * 15, Z + math.cos(a) * 15
        for dx, dz in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            m.blocs[(math.floor(x) + dx, 0, math.floor(z) + dz)] = ("Rayons", "or" if i % 2 else "blanc")
    return m


ASTRES = {"Soleil": soleil, "Lune": lune}
