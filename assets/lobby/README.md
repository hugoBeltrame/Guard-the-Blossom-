# Le lobby

Une petite île volante avec un pont, quatre cercles de groupe, un cercle pour le tuto et un grand cerisier. Validé par hugo.

- `lobby.py` fabrique l'île dans Blender. Il utilise les outils de la map (`meshkit`, `flora`, `props`, `terrain`), qui arriveront avec elle.
- `roblox/lobby_1.glb` et `lobby_2.glb` : les maillages à envoyer comme modèles privés, puis `Monter.maillages`.
- `roblox/LobbyData.luau` : le plan, à mettre dans `ReplicatedStorage.LobbyData`.
- `roblox/menus.glb` : les deux planches de dessins des menus, pour `Monter.menus`.
