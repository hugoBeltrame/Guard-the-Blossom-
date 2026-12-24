"""Couleurs de la map : cle -> (couleur vivante, couleur morte, emission vivante, emission morte)."""

PALETTE = {
    # terrain
    "Herbe":        ("#72e63c", "#77736c", 0, 0),
    "HerbeSombre":  ("#55c933", "#5d5a55", 0, 0),
    "Terre":        ("#e9b489", "#5b534d", 0, 0),
    "Sable":        ("#f3d9c4", "#75706b", 0, 0),
    "Pierre":       ("#b4adc4", "#54525a", 0, 0),
    "Roche":        ("#87675f", "#454246", 0, 0),
    "RocheSombre":  ("#4a3d49", "#232226", 0, 0),
    "RocheOrange":  ("#ee7d3c", "#625750", 0, 0),
    "RocheLilas":   ("#b7a4e0", "#5e5b68", 0, 0),
    "Neige":        ("#f6f6ff", "#8f8c92", 0, 0),
    "Eau":          ("#74b4ff", "#33343a", 0, 0),
    "Cascade":      ("#2f7bff", "#3a3a42", 0.15, 0),
    "Ecume":        ("#eef7ff", "#77757b", 0, 0),
    # vegetation
    "SakuraClair":  ("#ffd6f8", "#a39ca3", 0.10, 0),
    "SakuraFonce":  ("#dc62ea", "#736d75", 0.08, 0),
    "SakuraBois":   ("#6a3c38", "#7a716e", 0, 0),
    "CerisierRose": ("#ffa3e2", "#8f888d", 0, 0),
    "FeuilleVerte": ("#7fae2e", "#66625a", 0, 0),
    "FeuilleSombre":("#4b8428", "#4f4c47", 0, 0),
    "FleurCreme":   ("#fbeeb4", "#8d8880", 0, 0),
    "FeuilleOrange":("#ff8226", "#6e6159", 0, 0),
    "FeuilleRouge": ("#ee4a2a", "#655551", 0, 0),
    "Violet":       ("#a557e6", "#57525c", 0, 0),
    "Bois":         ("#b06640", "#443c38", 0, 0),
    "BoisClair":    ("#dfa066", "#5d544d", 0, 0),
    "BoisSombre":   ("#6d3b2a", "#322d2b", 0, 0),
    "Corde":        ("#ecd08a", "#6f695f", 0, 0),
    "Liane":        ("#56b52e", "#4b4944", 0, 0),
    # constructions
    "Rouge":        ("#e5322d", "#4e3f3e", 0, 0),
    "Marine":       ("#2b2f68", "#25252b", 0, 0),
    "Or":           ("#ffc53a", "#6b6354", 0, 0),
    "Blanc":        ("#fffaf2", "#8a8784", 0, 0),
    "Tissu":        ("#8f45e0", "#4a4650", 0, 0),
    "Lumiere":      ("#ffd56b", "#59544c", 5.0, 0),
    "Magie":        ("#ff7bea", "#8a2f22", 4.0, 2.5),
    "Noir":         ("#1c1722", "#0d0c0e", 0, 0),
    "Koi":          ("#ff6a2a", "#5c5552", 0, 0),
    # visibles seulement quand la zone est morte
    "Ronce":        ("#2a2528", "#1f1c1f", 0, 0),
    "Braise":       ("#ff4a1c", "#ff4a1c", 6.0, 6.0),
}


def srgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def linear(h):
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in srgb(h))
