"""Liste de tout l'arsenal : famille, modèles (niveaux) et fabrique de chaque objet."""
from armes import ARMES

CATALOGUE = {}
for nom, (f, mieux, geste) in ARMES.items():
    CATALOGUE[nom] = {"famille": "armes", "modeles": [nom, mieux], "fabrique": f, "geste": geste}
for module, famille in (("murs", "murs"), ("tourelles", "tourelles"), ("pieges", "pieges")):
    try:
        liste = getattr(__import__(module), famille.upper())
    except ModuleNotFoundError as e:
        if e.name != module:
            raise
        continue
    for nom, (f, modeles) in liste.items():
        CATALOGUE[nom] = {"famille": famille, "modeles": modeles, "fabrique": f}
