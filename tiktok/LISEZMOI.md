# Tournage des TikTok

Tout se passe dans une **copie locale** de la place. Rien n'est enregistré dans le vrai jeu.

1. En mode édition, dans la copie : créer `ReplicatedStorage.Tournage` avec les ModuleScripts `Horloge`, `Scenes`, `Camera`, `Plateau` (texte des fichiers du même nom), puis exécuter `Installer.luau`.
2. Lancer un essai solo. Côté joueur : `workspace.Rythme` (secondes réelles par image), puis `workspace.Filmer = "nom_de_scene autre_scene"` ou `"tout"`.
3. Le jeu avance d'un soixantième de seconde par image. `film.ps1` (dossier outils-video) capture la fenêtre, puis `trier.ps1` lit le code-barres à gauche et garde une image par numéro.
4. `workspace.Reperage = true` : trois images arrêtées par scène, pour vérifier vite les cadrages avant de tout filmer.
5. `encoder.py` (Blender) fait une vidéo par scène. L'image est couchée : `montage/monter.py` la redresse en vertical.
