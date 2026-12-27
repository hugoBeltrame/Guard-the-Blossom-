"""Les 20 TikTok. Un plan : (scène, début en secondes, durée en temps de musique, vitesse, options)."""
BOSS = ["Phalene", "Tisseuse", "Shogun", "Reine", "VerLotus", "Colosse", "Lucane", "Ryu"]
SCENES = (
    "lobby_tour lobby_pont lobby_cercle map_survol map_orbite map_etang map_ile map_monte map_sanctuaire map_torii "
    "cendre_avance cendre_renait cendre_morte cendre_foret nuit_tombe nuit_lune nuit_brume nuit_pluie nuit_petales terrier "
    "base_construit murs_monte bataille_dedans bataille_dehors bataille_haut tourelles pieges "
    + " ".join("boss_" + b for b in BOSS)
    + " colosse_arrive shogun_furie pov_fourmi defile arbre_attaque armes skins animaux course combat recolte "
    "lent_ryu lent_foret lent_cascade lent_sanctuaire lent_pont lent_nuit lent_colonne lent_marche lent_base lent_tourelles "
    + " ".join(f"duel_{v}_{b}" for b in ("Shogun", "Colosse", "Ryu") for v in ("dos", "face", "haut", "coups", "sol"))
    + " vague_mur vague_face vague_ciel vague_tourelle joue_combat joue_tourelles joue_compagnon"
).split()

# fichier, tempo exact, instant exact d'un premier temps (toutes CC0, opengameart.org)
MUSIQUES = {
    "ascend": ("1_ascend.wav", 130.0, 29.545), "psychic": ("10_psychic.wav", 95.0, 5.08), "lab": ("4_the_lab.wav", 144.0, 13.322),
    "temple": ("5_flying_temple.wav", 128.0, 20.63), "starting": ("2_starting_over.wav", 123.85, 79.15), "vessel": ("9_vessel_of_eternity.wav", 150.0, 38.388),
    "glory": ("6_glory_days.wav", 92.0, 66.52), "lost": ("7_lost_utopia.wav", 127.0, 59.991), "cauliflower": ("cauliflower.wav", 123.0, 15.385),
    "mystery": ("mysterygobrrrrr_0.ogg", 160.0, 11.998), "city": ("city-loop_0.mp3", 110.0, 8.201), "mass": ("project_mass_boss_battle.wav", 85.0, 14.12),
    "august": ("AugustUltraAmbience.wav", 60, 6), "august2": ("AugustUltraAmbience.wav", 60, 24), "august3": ("AugustUltraAmbience.wav", 60, 42),
    "mega": ("the_final_mega_boss.wav", 140.0, 20.137), "diamond": ("Black%20Diamond.mp3", 143.0, 107.0), "space": ("Space%20Bass%20Evil_0.ogg", 119.0, 19.972),
}
# Trois modèles, copiés des exemples de hugo :
#   lent      : trois longs plans de la map, un petit titre aux deux tiers, rien d'autre (plans en secondes)
#   cadre     : le jeu presque carré au milieu, la même image floue autour, titre au-dessus et nom dessous (plans en temps de musique)
#   telephone : le vrai jeu avec son interface, d'un seul coup, comme filmé sur l'écran (plan en secondes)
def duel(b):
    return [(f"duel_dos_{b}", 0.0, 5, 1), (f"duel_face_{b}", 0.1, 3, 1), (f"duel_coups_{b}", 0.05, 4, 1), (f"duel_haut_{b}", 0.1, 4, 1), (f"duel_sol_{b}", 0.1, 4, 1), (f"duel_dos_{b}", 0.9, 3, 1.0)]


SOUS = "bientôt dans Guard the Blossom !"
VIDEOS = {
    1: {"nom": "bientot", "style": "lent", "musique": "august", "titre": "Bientôt 🌸👀", "plans": [("lent_ryu", 0.3, 4.2, 1), ("lent_foret", 0.3, 4, 1), ("lent_cascade", 0.3, 4, 1)]},
    2: {"nom": "la-nuit-ils-sortent", "style": "lent", "musique": "august2", "titre": "La nuit, ils sortent 🌙🐜", "plans": [("lent_nuit", 0.3, 4.6, 1), ("lent_colonne", 0.3, 4, 1), ("lent_marche", 0.3, 4, 1)]},
    3: {"nom": "si-larbre-meurt", "style": "lent", "musique": "august3", "titre": "Si l'arbre meurt… 💀", "plans": [("cendre_avance", 0.8, 5.4, 1.2), ("cendre_morte", 0.1, 3.8, 1), ("cendre_renait", 0.2, 3.8, 1)]},
    4: {"nom": "construis-ta-base", "style": "lent", "musique": "city", "titre": "Construis ta base 🔨🌸", "plans": [("base_construit", 0.4, 5.2, 1.7), ("lent_tourelles", 0.3, 4.2, 1), ("lent_base", 0.3, 4, 1)]},
    5: {"nom": "le-shogun", "style": "cadre", "musique": "mega", "titre": "quand le Shogun arrive…", "sous": SOUS, "plans": duel("Shogun")},
    6: {"nom": "le-colosse", "style": "cadre", "musique": "diamond", "titre": "moi contre le Colosse…", "sous": SOUS, "plans": duel("Colosse")},
    7: {"nom": "ryu", "style": "cadre", "musique": "lab", "titre": "t'as peur des libellules ?", "sous": SOUS, "plans": duel("Ryu")},
    8: {"nom": "ma-base-contre-la-nuit", "style": "cadre", "musique": "vessel", "titre": "ma base contre la nuit…", "sous": SOUS, "plans": [("vague_face", 0.1, 6, 1), ("vague_mur", 0.1, 6, 1), ("vague_tourelle", 0.0, 5, 1), ("vague_ciel", 0.1, 6, 1), ("vague_mur", 1.7, 3, 1)]},
    9: {"nom": "je-cree-mon-jeu-epee", "style": "telephone", "musique": "city", "titre": "je crée un jeu Roblox où tu\ndéfends un arbre contre des insectes", "plans": [("joue_combat", 0.1, 9.8, 1)]},
    10: {"nom": "je-cree-mon-jeu-tourelles", "style": "telephone", "musique": "space", "titre": "les tourelles marchent enfin\ndans mon jeu Roblox", "plans": [("joue_tourelles", 0.1, 10.8, 1)]},
}


def controle():
    for n, v in VIDEOS.items():
        for p in v["plans"]:
            assert p[0] in SCENES, (n, p[0])
