"""Recouvre une forme par quelques grandes boîtes : c'est ce qui fait les hitbox."""
import numpy as np


def couvrir(occ, reste=.02, maxi=40, mini=1):
    """occ : cases pleines (booléens). Renvoie des boîtes (i0, j0, k0, i1, j1, k1) entièrement dans la forme,
    des plus grandes aux plus petites, jusqu'à ce qu'il ne manque que la part `reste`."""
    occ = occ.copy()
    libre = occ.copy()                    # cases pas encore couvertes
    total = occ.sum()
    boites = []
    # sommes cumulées de la forme entière : une boîte a le droit de repasser sur une case déjà couverte
    S = np.zeros(np.array(occ.shape) + 1, np.int64)
    S[1:, 1:, 1:] = occ.cumsum(0).cumsum(1).cumsum(2)

    def volume(b, T):
        a, c, e, x, y, z = b
        return (T[x, y, z] - T[a, y, z] - T[x, c, z] - T[x, y, e] + T[a, c, z] + T[a, y, e] + T[x, c, e] - T[a, c, e])

    rng = np.random.default_rng(1)
    n = occ.shape
    while libre.sum() > reste * total and len(boites) < maxi:
        ou = np.argwhere(libre)
        R = np.zeros_like(S)
        R[1:, 1:, 1:] = libre.cumsum(0).cumsum(1).cumsum(2)
        mieux, note = None, 0
        for g in ou[rng.permutation(len(ou))[:36]]:
            for ordre in ((0, 1, 2), (1, 0, 2), (2, 1, 0), (0, 2, 1)):
                b = [*g, *(g + 1)]
                bouge = True
                while bouge:
                    bouge = False
                    for a in ordre:
                        for bord, pas in ((a, -1), (a + 3, 1)):
                            while True:
                                c = list(b)
                                c[bord] += pas
                                if c[bord] < 0 or c[bord] > n[a]:
                                    break
                                if volume(c, S) != (c[3] - c[0]) * (c[4] - c[1]) * (c[5] - c[2]):
                                    break
                                b, bouge = c, True
                gagne = volume(b, R)
                if gagne > note:
                    mieux, note = b, gagne
        if note < mini:
            break
        boites.append(tuple(int(v) for v in mieux))
        a, c, e, x, y, z = mieux
        libre[a:x, c:y, e:z] = False
    return boites
