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
    + " vague_mur vague_face vague_ciel vague_tourelle joue_combat joue_tourelles joue_compagnon "
    "loin_carte loin_carte2 loin_arbre loin_chemin loin_torii loin_pont loin_etang loin_ile loin_cascade loin_sanctuaire loin_foret loin_derriere loin_sommet "
    "loin_nuit_tombe loin_colonne loin_base loin_construit loin_vague_ciel loin_vague_cote loin_vague_dos loin_Shogun loin_Colosse loin_Ryu loin_Reine loin_Lucane loin_Tisseuse "
    "loin_course loin_combat loin_cendre loin_renait lent_phalene "
    "large_nuit_carte large_nuit_arbre large_nuit_pont large_nuit_foret large_nuit_ile large_lune large_petales large_pluie "
    "large_tour large_monte large_descend large_traverse large_base_nuit large_defile large_recolte large_geants1 large_geants2"
).split()
# le code-barres s'arrête à 127 scènes : ces plans ont pris la place de duels abandonnés
for ancien, nouveau in {"duel_dos_Colosse": "dev_intro", "duel_face_Colosse": "dev_ciel", "duel_haut_Colosse": "dev_voyage", "duel_coups_Colosse": "dev_boss1", "duel_sol_Colosse": "dev_boss2"}.items():
    SCENES[SCENES.index(ancien)] = nouveau

# fichier, tempo exact, instant exact d'un premier temps (toutes CC0, opengameart.org)
# seul le tempo sert encore : les vidéos sont sans musique
MUSIQUES = {
    "ascend": ("1_ascend.wav", 130.0, 29.545), "psychic": ("10_psychic.wav", 95.0, 5.08), "lab": ("4_the_lab.wav", 144.0, 13.322),
    "temple": ("5_flying_temple.wav", 128.0, 20.63), "starting": ("2_starting_over.wav", 123.85, 79.15), "vessel": ("9_vessel_of_eternity.wav", 150.0, 38.388),
    "glory": ("6_glory_days.wav", 92.0, 66.52), "lost": ("7_lost_utopia.wav", 127.0, 59.991), "cauliflower": ("cauliflower.wav", 123.0, 15.385),
    "mystery": ("mysterygobrrrrr_0.ogg", 160.0, 11.998), "city": ("city-loop_0.mp3", 110.0, 8.201), "mass": ("project_mass_boss_battle.wav", 85.0, 14.12),
    "august": ("AugustUltraAmbience.wav", 60, 6), "august2": ("AugustUltraAmbience.wav", 60, 24), "august3": ("AugustUltraAmbience.wav", 60, 42),
    "mega": ("the_final_mega_boss.wav", 140.0, 20.137), "diamond": ("Black%20Diamond.mp3", 143.0, 107.0), "space": ("Space%20Bass%20Evil_0.ogg", 119.0, 19.972),
}
# Deux modèles, copiés des exemples de hugo, tout en anglais :
#   lent  : vidéo verticale, trois longs plans de la map, un petit titre aux deux tiers (plans en secondes)
#   large : vidéo horizontale, plans de loin qui s'enchaînent en rythme, un mot au centre aux couleurs inversées,
#           des bandes noires qui s'ouvrent au début et se ferment à la fin (plans en temps de musique)
VIDEOS = {
    1: {"nom": "soon-the-map", "style": "large", "musique": "ascend", "titre": "SOON.", "police": "rond", "plans": [
        ("loin_carte", 0.2, 4, 1), ("loin_foret", 0.2, 3, 1), ("loin_pont", 0.2, 3, 1), ("loin_torii", 0.2, 3, 1), ("loin_ile", 0.2, 3, 1),
        ("loin_etang", 0.2, 3, 1), ("loin_sommet", 0.2, 3, 1), ("loin_sanctuaire", 0.2, 3, 1), ("loin_carte2", 0.85, 4, 1)]},
    2: {"nom": "its-coming", "style": "large", "musique": "mega", "titre": "iT'S COMiNG...", "police": "bulle", "ouvre": 1.9, "plans": [
        ("loin_derriere", 0.1, 2, 1), ("loin_torii", 0.4, 1, 1), ("loin_etang", 0.4, 1, 1), ("loin_cascade", 0.4, 1, 1), ("loin_foret", 0.4, 1, 1), ("loin_sanctuaire", 0.4, 1, 1),
        ("loin_chemin", 0.1, 9, 1), ("loin_carte2", 0.85, 4, 1), ("loin_arbre", 0.6, 5, 1), ("loin_carte", 0.4, 4, 1)]},
    3: {"nom": "coming-soon-ryu", "style": "lent", "musique": "august", "titre": "Coming soon 🌸👀", "plans": [("lent_ryu", 0.8, 4.1, 1), ("lent_foret", 0.3, 4, 1), ("lent_cascade", 0.3, 4, 1)]},
    4: {"nom": "coming-soon-gameplay", "style": "large", "musique": "vessel", "titre": "COMING SOON", "police": "rond", "plans": [
        ("loin_construit", 0.2, 5, 1.6), ("loin_base", 0.2, 4, 1), ("loin_vague_ciel", 0.2, 4, 1), ("loin_combat", 0.4, 5, 1), ("loin_vague_dos", 0.2, 4, 1), ("loin_vague_cote", 0.9, 4, 1), ("loin_combat", 2.9, 4, 1)]},
    5: {"nom": "soon-the-bosses", "style": "large", "musique": "diamond", "titre": "SOON.", "police": "rond", "hauteur": 0.8, "plans": [
        ("loin_Ryu", 0.2, 5, 1), ("loin_Shogun", 0.2, 5, 1), ("loin_Reine", 0.2, 5, 1), ("loin_Colosse", 0.2, 5, 1), ("loin_Lucane", 0.2, 5, 1)]},
    6: {"nom": "the-night-is-coming", "style": "lent", "musique": "august2", "titre": "The night is coming 🌙👀", "plans": [("lent_nuit", 0.3, 4.6, 1), ("lent_colonne", 0.3, 4, 1), ("lent_marche", 0.3, 4, 1)]},
    7: {"nom": "are-you-ready", "style": "large", "musique": "lab", "titre": "ARE YOU READY?", "police": "bulle", "plans": [
        ("loin_course", 0.2, 5, 1), ("loin_construit", 0.4, 5, 1.6), ("loin_base", 1.35, 3, 1), ("loin_vague_dos", 0.2, 5, 1), ("loin_combat", 0.3, 5, 1), ("loin_Colosse", 0.2, 4, 1), ("loin_vague_ciel", 0.3, 5, 1)]},
    8: {"nom": "new-roblox-game", "style": "lent", "musique": "city", "titre": "New Roblox game soon 🔥👀", "plans": [("lent_base", 0.3, 4.2, 1), ("lent_tourelles", 0.3, 4.2, 1), ("lent_sanctuaire", 0.3, 4, 1)]},
    9: {"nom": "protect-the-tree", "style": "large", "musique": "mass", "titre": "PROTECT THE TREE.", "police": "rond", "plans": [
        ("loin_arbre", 0.6, 3, 1), ("loin_cendre", 0.2, 6, 1.1), ("loin_colonne", 0.5, 2, 1), ("loin_renait", 0.2, 5, 1.05)]},
    10: {"nom": "coming-soon-moth", "style": "lent", "musique": "august3", "titre": "Coming soon 🦋👀", "plans": [("lent_phalene", 0.3, 4.4, 1), ("lent_pont", 0.3, 4, 1), ("lent_foret", 0.9, 4, 1)]},
    11: {"nom": "soon-by-night", "style": "large", "musique": "lab", "titre": "SOON.", "police": "rond", "plans": [
        ("large_nuit_carte", 0.2, 4, 1), ("large_nuit_pont", 0.2, 3, 1), ("large_nuit_foret", 0.2, 3, 1), ("large_lune", 0.2, 4, 1), ("large_nuit_ile", 0.2, 3, 1), ("large_petales", 0.2, 4, 1), ("large_pluie", 0.2, 4, 1), ("large_nuit_arbre", 0.2, 5, 1)]},
    12: {"nom": "its-coming-giants", "style": "large", "musique": "mega", "titre": "iT'S COMiNG...", "police": "bulle", "ouvre": 1.9, "plans": [
        ("loin_nuit_tombe", 0.8, 6, 1.3), ("large_geants2", 0.2, 6, 1), ("loin_Colosse", 0.4, 3, 1), ("loin_Shogun", 0.4, 3, 1), ("large_geants1", 0.2, 7, 1)]},
    13: {"nom": "coming-soon-one-shot", "style": "large", "musique": "ascend", "titre": "COMING SOON", "police": "rond", "plans": [("large_descend", 0.1, 10, 1), ("large_tour", 0.2, 11, 1.1)]},
    14: {"nom": "day-or-night", "style": "large", "musique": "ascend", "titre": "DAY OR NIGHT?", "police": "bulle", "plans": [
        ("loin_carte", 0.3, 3, 1), ("large_nuit_carte", 0.3, 3, 1), ("loin_foret", 0.2, 3, 1), ("large_nuit_foret", 0.2, 3, 1), ("loin_pont", 0.2, 3, 1), ("large_nuit_pont", 0.2, 3, 1), ("loin_ile", 0.2, 3, 1), ("large_nuit_ile", 0.2, 3, 1), ("loin_nuit_tombe", 0.6, 5, 1.4)]},
    15: {"nom": "too-many-bugs", "style": "large", "musique": "vessel", "titre": "TOO MANY BUGS", "police": "bulle", "plans": [
        ("large_defile", 0.2, 6, 1), ("loin_colonne", 0.2, 5, 1), ("loin_combat", 0.2, 6, 1), ("large_base_nuit", 0.2, 6, 1), ("loin_vague_ciel", 0.2, 6, 1)]},
    16: {"nom": "soon-gather-build-defend", "style": "large", "musique": "vessel", "titre": "SOON.", "police": "rond", "plans": [
        ("large_recolte", 0.2, 5, 1), ("loin_course", 0.2, 5, 1), ("loin_construit", 0.2, 6, 1.5), ("loin_nuit_tombe", 0.8, 5, 1.5), ("large_base_nuit", 0.3, 5, 1), ("loin_combat", 1.5, 5, 1)]},
    17: {"nom": "its-coming-fly", "style": "large", "musique": "mega", "titre": "iT'S COMiNG...", "police": "bulle", "ouvre": 1.9, "plans": [("large_traverse", 0.1, 11, 1), ("large_monte", 0.1, 11, 1), ("large_nuit_carte", 0.3, 5, 1)]},
    18: {"nom": "are-you-ready-bosses", "style": "large", "musique": "diamond", "titre": "ARE YOU READY?", "police": "bulle", "plans": [
        ("large_geants1", 0.1, 5, 1), ("loin_Reine", 0.2, 4, 1), ("loin_Tisseuse", 0.2, 4, 1), ("loin_Lucane", 0.2, 4, 1), ("loin_Ryu", 0.2, 4, 1), ("large_geants2", 0.8, 6, 1)]},
    19: {"nom": "coming-soon-tour", "style": "large", "musique": "lab", "titre": "COMING SOON", "police": "rond", "plans": [
        ("large_tour", 0.2, 6, 1), ("loin_sommet", 0.2, 3, 1), ("loin_etang", 0.2, 3, 1), ("loin_cascade", 0.2, 3, 1), ("loin_sanctuaire", 0.2, 3, 1), ("large_traverse", 1.0, 5, 1), ("large_monte", 1.4, 7, 1.2)]},
    20: {"nom": "special-nights", "style": "large", "musique": "ascend", "titre": "SOON.", "police": "rond", "plans": [
        ("loin_nuit_tombe", 1.0, 5, 1.3), ("large_lune", 0.2, 5, 1), ("large_petales", 0.2, 5, 1), ("large_pluie", 0.2, 5, 1), ("large_nuit_arbre", 0.2, 6, 1)]},
    21: {"nom": "soon-run", "style": "large", "musique": "ascend", "titre": "COMING SOON", "police": "bulle", "plans": [
        ("loin_course", 0.1, 5, 1), ("loin_torii", 0.1, 3, 1), ("loin_sanctuaire", 0.1, 3, 1), ("loin_etang", 0.1, 3, 1), ("loin_cascade", 0.1, 3, 1), ("loin_derriere", 0.1, 3, 1), ("loin_sommet", 0.1, 4, 1), ("loin_carte", 0.1, 5, 1)]},
    22: {"nom": "its-coming-day-to-night", "style": "large", "musique": "mega", "titre": "iT'S COMiNG...", "police": "bulle", "ouvre": 1.9, "plans": [
        ("loin_carte", 0.1, 5, 1), ("loin_pont", 0.2, 3, 1), ("loin_foret", 0.2, 3, 1), ("loin_vague_cote", 0.2, 5, 1), ("loin_Reine", 0.2, 4, 1), ("loin_combat", 1.0, 5, 1), ("loin_Ryu", 0.2, 5, 1)]},
    # montées avec les plans filmés le 28 décembre au soir
    31: {"nom": "the-night-is-coming", "style": "lent", "musique": "august", "titre": "The night is coming 🌙👀", "plans": [("lent_nuit", 0.3, 5.2, 1), ("lent_colonne", 0.2, 4.5, 1)]},
    32: {"nom": "new-roblox-game", "style": "lent", "musique": "august", "titre": "New Roblox game soon 🔥👀", "plans": [("lent_base", 0.3, 4.2, 1), ("lent_tourelles", 0.1, 3.7, 1), ("lent_sanctuaire", 0.2, 4.2, 1)]},
    33: {"nom": "coming-soon-moth", "style": "lent", "musique": "august", "titre": "Coming soon 🦋👀", "plans": [("lent_phalene", 0.4, 4.5, 1), ("lent_colonne", 0.4, 3.6, 1), ("lent_base", 0.8, 4, 1)]},
    34: {"nom": "its-coming-night-falls", "style": "large", "musique": "lab", "titre": "iT'S COMiNG...", "police": "bulle", "ouvre": 1.4, "hauteur": 0.8, "plans": [
        ("loin_nuit_tombe", 0.4, 8, 1.2), ("loin_colonne", 0.2, 5, 1), ("loin_Tisseuse", 0.2, 5, 1), ("loin_vague_dos", 0.4, 5, 1), ("loin_Ryu", 0.2, 5, 1)]},
    35: {"nom": "soon-they-come", "style": "large", "musique": "ascend", "titre": "SOON.", "police": "rond", "plans": [
        ("loin_chemin", 0.4, 6, 1), ("loin_nuit_tombe", 0.9, 6, 1.2), ("loin_colonne", 0.1, 6, 1), ("loin_combat", 0.4, 5, 1), ("loin_vague_ciel", 0.2, 5, 1)]},
    # comme l'exemple de hugo du 28/12 à 20h04 (@elfpy_) : les devs sur des caisses, le ciel, la map, les gros plans
    40: {"nom": "what-1-developer-can-create", "style": "lent", "musique": "august", "titre": "What 1 developer can create\nin 1 month", "taille": 68, "hauteur": 0.25, "plans": [
        ("dev_intro", 0, 6.0, 1, (1.24, 0.45, 0.37, 3.9, 5.5)), ("dev_ciel", 0.1, 3.5, 1), ("lent_base", 0.5, 1.4, 1), ("lent_tourelles", 0.9, 1.4, 1), ("lent_sanctuaire", 0.5, 1.4, 1),
        ("dev_voyage", 0, 9, 1), ("dev_boss1", 0, 3.6, 1, (1.12, 0.5, 0, 90, 91)), ("dev_boss2", 0, 3.2, 1, (1.12, 0.5, 0, 90, 91))]},
}
# la même sans la durée, au cas où le jeu a pris plus d'un mois
VIDEOS[41] = VIDEOS[40] | {"nom": "what-1-developer-can-create-sans-duree", "titre": "What 1 developer\ncan create"}


def controle():
    for n, v in VIDEOS.items():
        for p in v["plans"]:
            assert p[0] in SCENES, (n, p[0])
