# Tournage des TikTok

Tout se passe dans une **copie locale** de la place. Rien n'est enregistré dans le vrai jeu.

1. En mode édition, dans la copie : créer `ReplicatedStorage.Tournage` avec les ModuleScripts `Horloge`, `Scenes`, `Camera`, `Plateau` (texte des fichiers du même nom), puis exécuter `Installer.luau`.
2. Lancer un essai solo. Côté joueur : `workspace.Rythme` (secondes réelles par image), puis `workspace.Filmer = "nom_de_scene autre_scene"` ou `"tout"`.
3. Le jeu avance d'un soixantième de seconde par image. `Capteur.exe` lit le code-barres à gauche de l'écran et garde une image par numéro.
4. `encoder.py` (Blender) fait une vidéo par scène. L'image est couchée : le montage la redresse en vertical.
