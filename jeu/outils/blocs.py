"""Transforme les blocs d'un modèle en grandes boîtes, pour le montrer avec de simples Parts dans Roblox."""

VOISINS = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))


def nuance(nom, noms):
    """bois_c et bois_s deviennent bois : moins de couleurs, donc de plus grandes boîtes."""
    if nom.startswith("lueur"):
        return nom
    base = nom.rsplit("_", 1)[0] if nom[-2:] in ("_c", "_s") else nom
    return base if base in noms else nom


def grossir(blocs):
    """Regroupe les blocs d'une pièce par 2 x 2 x 2 : bien moins de boîtes pour les insectes, qui sont nombreux."""
    cases = {}
    for (i, j, k), c in blocs.items():
        cases.setdefault((i // 2, j // 2, k // 2), []).append(c)
    seuil = 3 if len(blocs) > 24 else 1
    gardees = {p: l for p, l in cases.items() if len(l) >= seuil} or cases
    return {p: max(sorted(set(l)), key=l.count) for p, l in gardees.items()}


def boites(modele, gros=False):
    """[(os, mini, maxi, couleur)], en blocs."""
    pieces = {}
    for p, (os, c) in modele.blocs.items():
        pieces.setdefault(os, {})[p] = nuance(c, modele.palette)
    if gros:
        pieces = {os: grossir(b) for os, b in pieces.items()}
    pas = 2 if gros else 1
    res = []
    for os, blocs in pieces.items():
        dedans = {p for p in blocs if all((p[0] + a, p[1] + b, p[2] + c) in blocs for a, b, c in VOISINS)}
        reste = {p: c for p, c in blocs.items() if p not in dedans}
        while reste:
            depart = min(reste)
            coul = reste[depart]
            meilleur = None
            for ordre in ((0, 1, 2), (1, 2, 0), (2, 0, 1), (0, 2, 1), (1, 0, 2), (2, 1, 0)):
                mini, maxi = list(depart), list(depart)
                for axe in ordre:
                    for sens in (1, -1):
                        while True:
                            u, v = [a for a in range(3) if a != axe]
                            w = maxi[axe] + 1 if sens > 0 else mini[axe] - 1
                            ok = True
                            for i in range(mini[u], maxi[u] + 1):
                                for j in range(mini[v], maxi[v] + 1):
                                    q = [0, 0, 0]
                                    q[axe], q[u], q[v] = w, i, j
                                    q = tuple(q)
                                    if q not in dedans and blocs.get(q) != coul:
                                        ok = False
                                        break
                                if not ok:
                                    break
                            if not ok:
                                break
                            if sens > 0:
                                maxi[axe] = w
                            else:
                                mini[axe] = w
                couvre = [(i, j, k) for i in range(mini[0], maxi[0] + 1) for j in range(mini[1], maxi[1] + 1)
                          for k in range(mini[2], maxi[2] + 1) if (i, j, k) in reste]
                if meilleur is None or len(couvre) > len(meilleur[2]):
                    meilleur = (tuple(mini), tuple(maxi), couvre)
            for p in meilleur[2]:
                del reste[p]
            res.append((os, tuple(v * pas for v in meilleur[0]), tuple((v + 1) * pas for v in meilleur[1]), coul))
    return res
