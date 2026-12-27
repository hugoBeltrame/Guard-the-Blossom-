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
    "mega": ("the_final_mega_boss.wav", 140.0, 20.137), "diamond": ("Black%20Diamond.mp3", 143.0, 107.0), "space": ("Space%20Bass%20Evil_0.ogg", 119.0, 19.972),
}
I = {"impact": True}
S = {"souffle": True}
GRAND = {"taille": 190, "doux": True}

E = {"eclair": True}
B = {"bat": True}


def nom(texte, debut, duree=2, **o):
    """Petit nom sous le sujet, le temps d'un plan."""
    return (texte, debut, debut + duree, {"taille": 84, "y": 1420, **o})


def noms(liste, depart, pas):
    return [nom(t, depart + i * pas, pas) for i, t in enumerate(liste)]


# Dans les scènes en série, le sujet change toutes les x secondes : la vitesse est réglée pour tomber sur les temps.
VIDEOS = {
    1: {"nom": "bientot", "musique": "ascend", "intro": 4, "bandes": 3, "titres": [("BIENTÔT.", 0, None, GRAND)],
        "plans": [("map_survol", 0.2, 4, 1), ("map_orbite", 0.5, 4, 1.1, I), ("map_etang", 0.3, 4, 1.1), ("map_ile", 1.6, 4, 1.1), ("nuit_tombe", 1.2, 6, 1.1), ("map_torii", 0.4, 2, 1.1), ("map_monte", 0.6, 4, 1.1)]},
    2: {"nom": "protege-cet-arbre", "musique": "glory", "intro": 4, "titres": [("Si cet arbre meurt,\ntout meurt avec lui", 0, None, {"taille": 98})],
        "plans": [("map_orbite", 0.5, 4, 1), ("cendre_avance", 0.8, 9, 1.2, I), ("cendre_morte", 0.3, 4, 1)]},
    3: {"nom": "le-jour-la-nuit", "musique": "temple", "intro": 8, "titres": [("Le jour,\ntu construis", 0, 8), ("La nuit,\ntu survis", 8, None)],
        "plans": [("recolte", 0.2, 3, 1.1), ("base_construit", 2, 5, 1.6), ("terrier", 0.5, 4, 1.1, I), ("bataille_dedans", 1, 5, 1.1), ("combat", 1, 4, 1), ("bataille_dehors", 1.5, 5, 1.1)]},
    4: {"nom": "ma-base-en-10-secondes", "musique": "cauliflower", "titres": [("Ma base en\n10 secondes ⏱".replace(" ⏱", ""), 0, None)],
        "plans": [("base_construit", 0.3, 20, 1.0, I), ("bataille_haut", 0.5, 6, 1, I)]},
    5: {"nom": "quel-boss", "musique": "mass", "titres": [("Lequel te fait\nle plus peur ?", 0, None)] + noms([], 0, 2),
        "plans": [(f"boss_{b}", 0.1, 2, 1.25, I if i % 2 == 0 else S) for i, b in enumerate(["Phalene", "Tisseuse", "Lucane", "Reine", "VerLotus", "Colosse", "Shogun", "Ryu"])]},
    6: {"nom": "quelle-tourelle", "musique": "city", "titres": [("Tu poses laquelle\nen premier ?", 0, None)],
        "plans": [("tourelles", 0.0, 21, 0.995)]},
    7: {"nom": "boss-nuit-10", "musique": "mega", "intro": 8, "titres": [("Le boss de\nla nuit 10", 0, None)],
        "plans": [("terrier", 0.3, 5, 1), ("colosse_arrive", 0.2, 3, 1), ("colosse_arrive", 1.6, 10, 1, I), ("boss_Colosse", 0.1, 5, 1, I), ("arbre_attaque", 0.3, 5, 1, I)]},
    8: {"nom": "ton-compagnon", "musique": "space", "titres": [("Tu prends lequel\navec toi ?", 0, None)],
        "plans": [("course", 0.4, 4, 1), ("animaux", 0.0, 21, 1.0053)]},
    9: {"nom": "une-epee-10-skins", "musique": "starting", "intro": 2, "titres": [("1 épée, 10 skins", 0, None)],
        "plans": [("skins", 0.0, 2, 0.93), ("skins", 0.9, 16, 1.032, I)]},
    10: {"nom": "mon-fort-contre-la-vague", "musique": "vessel", "intro": 8, "titres": [("Mon fort vs\nune nuit entière", 0, None)],
         "plans": [("nuit_tombe", 0.9, 5, 1.6), ("terrier", 0.5, 3, 1), ("bataille_dehors", 0.4, 9, 1, I), ("bataille_haut", 0.6, 7, 1), ("bataille_dedans", 0.8, 10, 1, I)]},
    11: {"nom": "pieges", "musique": "mystery", "titres": [("Les pièges les plus\nsatisfaisants", 0, None, {"taille": 98})],
         "plans": [("pieges", 0.0, 28, 1.0)]},
    12: {"nom": "nuits-speciales", "musique": "psychic", "titres": [("Chaque nuit\npeut changer", 0, None)] + noms(["Lune de sang", "Nuit de brume", "Nuit de pluie", "Nuit des pétales"], 2, 4),
         "plans": [("nuit_tombe", 0.9, 2, 2.2), ("nuit_lune", 0.2, 4, 1, I), ("nuit_brume", 0.2, 4, 1), ("nuit_pluie", 0.2, 4, 1), ("nuit_petales", 0.2, 4, 1)]},
    13: {"nom": "le-lobby", "musique": "lost", "bandes": 2, "titres": [("Le lobby 😳".replace(" 😳", ""), 0, None, {"taille": 170, "doux": True})],
         "plans": [("lobby_tour", 0.2, 9, 1), ("lobby_pont", 0.2, 8, 1.1, I), ("lobby_cercle", 0.2, 5, 1.1)]},
    14: {"nom": "pov-fourmi", "musique": "diamond", "titres": [("POV : t'es une fourmi\net il y a un arbre à manger", 0, None, {"taille": 76})],
         "plans": [("pov_fourmi", 0.1, 18, 1), ("bataille_dehors", 0.5, 5, 1, I)]},
    15: {"nom": "16-armes", "musique": "lab", "titres": [("16 armes.\nTu prends laquelle ?", 0, None, {"taille": 96})],
         "plans": [("armes", 0.0, 24, 0.992)]},
    16: {"nom": "phase-2", "musique": "mass", "titres": [("Quand tu crois\nque c'est fini…", 0, None)],
         "plans": [("shogun_furie", 0.0, 9, 1), ("boss_Shogun", 0.1, 3, 1, I)]},
    17: {"nom": "nuit-1-nuit-30", "musique": "ascend", "intro": 6, "titres": [("Nuit 1", 0, 6, {"taille": 170}), ("Nuit 30", 6, None, {"taille": 170})],
         "plans": [("nuit_brume", 0.2, 6, 1), ("bataille_dehors", 0.5, 5, 1, I), ("boss_Ryu", 0.1, 4, 1), ("shogun_furie", 3, 4, 1), ("arbre_attaque", 0.5, 7, 1)]},
    18: {"nom": "ameliore-tes-murs", "musique": "city", "titres": [("Bois → pierre → sakura", 0, None, {"taille": 84})],
         "plans": [("murs_monte", 0.2, 10, 1), ("bataille_dedans", 2, 6, 1, I)]},
    19: {"nom": "ils-arrivent", "musique": "psychic", "titres": [("Ils veulent tous\nton arbre", 0, None)],
         "plans": [("defile", 0.3, 16, 1.1)]},
    20: {"nom": "combien-de-nuits", "musique": "temple", "intro": 4, "titres": [("Tu tiendrais\ncombien de nuits ?", 0, None)],
         "plans": [("nuit_tombe", 0.9, 4, 2), ("combat", 0.6, 5, 1, I), ("bataille_haut", 0.6, 4, 1), ("boss_Lucane", 0.1, 4, 1), ("cendre_foret", 0.4, 5, 1), ("cendre_renait", 0.4, 6, 1.1, I)]},
}


def controle():
    for n, v in VIDEOS.items():
        for p in v["plans"]:
            assert p[0] in SCENES, (n, p[0])
