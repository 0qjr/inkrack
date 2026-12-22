# inkrack

Une imprimante à billets pour FiveM qui produit de l'argent sale, chauffe, s'améliore, se vole et se détruit.

[English version](README.md)

![Rendu du modèle de l'imprimante, avec son écran et sa feuille de billets](docs/printer.png)

![La même imprimante neuve, sans papier ni encre](docs/printer-empty.png)

![Panneau de l'imprimante avec l'argent, le papier, l'encre, la chaleur et les améliorations](docs/panel.fr.png)

L'imprimante est un objet que l'on pose au sol. Quand elle tourne, elle remplit son bac, consomme du papier et de l'encre, et chauffe. Si personne ne la refroidit, elle fume, brûle, puis explose avec l'argent dedans. Une feuille de billets défile sur ses rouleaux, puis elle est coupée et tombe dans le bac, où la pile monte avec l'argent. L'écran de la machine montre en direct le même montant que le menu et passe à l'orange, puis au rouge, quand elle chauffe. Le rouleau de papier diminue en trois étapes, puis disparaît quand il est vide. Elle fait du bruit : les autres joueurs peuvent donc la trouver, la vider ou la détruire.

## Installation

Il faut un serveur avec OneSync, une base MySQL ou MariaDB, et ces ressources : [ox_lib](https://github.com/overextended/ox), [oxmysql](https://github.com/overextended/oxmysql), [ox_target](https://github.com/overextended/ox_target) et [ox_inventory](https://github.com/overextended/ox_inventory). Aucun framework n'est appelé directement : l'argent est géré sous forme d'objets.

1. Placez ce dossier dans `resources` en gardant le nom `inkrack`.
2. Exécutez `sql/install.sql` dans votre base.
3. Copiez les quatre fichiers PNG de `install` dans `ox_inventory/web/images`.
4. Ajoutez ces objets dans `ox_inventory/data/items.lua` :

```lua
['money_printer'] = {
    label = 'Imprimante à billets',
    weight = 8000,
    stack = false,
    client = { image = 'money_printer.png', export = 'inkrack.usePrinter' },
},
['printer_ink'] = {
    label = "Cartouche d'encre",
    weight = 500,
    client = { image = 'printer_ink.png' },
},
['printer_paper'] = {
    label = 'Rouleau de papier',
    weight = 1000,
    client = { image = 'printer_paper.png' },
},
['printer_coolant'] = {
    label = 'Liquide de refroidissement',
    weight = 700,
    client = { image = 'printer_coolant.png' },
},
```

5. Démarrez la ressource après ses dépendances dans `server.cfg` :

```cfg
ensure oxmysql
ensure ox_lib
ensure ox_target
ensure ox_inventory
ensure inkrack
```

## Utilisation

Donnez vous le nécessaire avec la commande d'ox_inventory, où `1` est votre identifiant de joueur :

```
/giveitem 1 money_printer 1
/giveitem 1 printer_coolant 5
/giveitem 1 printer_ink 5
/giveitem 1 printer_paper 5
```

La ressource ne distribue pas les objets : c'est au serveur de choisir où les joueurs trouvent l'imprimante, le papier, l'encre et le liquide. Pour les vendre, ajoutez les à un magasin dans `ox_inventory/data/shops.lua`.

1. Utilisez l'imprimante depuis l'inventaire, visez un endroit plat, tournez la avec la molette et appuyez sur `E`.
2. Ciblez l'imprimante pour ouvrir son panneau, puis mettez du papier et de l'encre. Une imprimante neuve est vide et ne démarre pas sans les deux.
3. Ciblez la de nouveau pour prendre l'argent, la refroidir ou la détruire.

| Action | Qui peut la faire | Coût |
|---|---|---|
| Récupérer l'argent | Toute personne proche, ou seulement le propriétaire si le vol est désactivé | Aucun |
| Refroidir | Toute personne proche | Un liquide de refroidissement |
| Changer l'encre | Toute personne proche | Une cartouche |
| Mettre du papier | Toute personne proche | Un rouleau |
| Améliorer | Propriétaire | Argent liquide |
| Ranger | Propriétaire, une fois le bac vide | Aucun |
| Détruire | Toute personne proche | Huit secondes |

Avec les réglages par défaut, une imprimante rapporte 40 par minute, explose après 25 minutes sans refroidissement, vide un rouleau de papier en 31 minutes et une cartouche en 40 minutes. Sans papier ou sans encre, elle s'arrête. Le papier, l'encre, la chaleur et les améliorations restent sur l'objet quand on la range.

Une imprimante ne tourne que si son propriétaire est connecté. Les imprimantes et leur contenu sont enregistrés chaque minute et à l'arrêt de la ressource.

## Configuration

Tout se règle dans `config.lua`.

| Réglage | Défaut | Rôle |
|---|---|---|
| `model` | `inkrack_printer` | Objet posé au sol. Les pièces mobiles n'apparaissent que sur le modèle fourni |
| `items` | Voir le fichier | Noms des objets, gain et paiement |
| `printersPerPlayer` | 2 | Nombre d'imprimantes par joueur |
| `allowTheft` | `true` | Permet aux autres joueurs de prendre l'argent |
| `smashSeconds` | 8 | Durée pour détruire une imprimante |
| `distances` | Voir le fichier | Pose, utilisation, écart, affichage, animation et son, en mètres |
| `machine` | Voir le fichier | Argent, bac, chaleur, encre et papier, par minute |
| `upgrades` | Trois niveaux chacune | Prix de chaque niveau et effet |
| `explosion` | 3 mètres, 40 de dégâts | Rayon et dégâts |

La langue suit celle d'ox_lib. Le français et l'anglais sont inclus :

```cfg
setr ox:locale fr
```

## Protection

Le serveur calcule l'argent, la chaleur, l'encre et le papier à partir du temps écoulé. Le client refait le même calcul, mais seulement pour dessiner l'écran, et n'envoie que le nom d'une action. Pour chaque action, le serveur vérifie la distance, la santé du joueur, le propriétaire et les objets, et limite la fréquence.

## Tests

Les calculs et le fichier du serveur s'exécutent hors du jeu avec Lua 5.4 :

```
$ lua5.4 tests/run.lua
55 passed, 0 failed
```

## Limites connues

* Le propriétaire est l'identifiant `license` : tous les personnages d'un même compte partagent leurs imprimantes et leur limite.
* Les imprimantes ne fonctionnent que dans le routing bucket par défaut. Elles ne peuvent pas être posées dans un intérieur instancié.
* Chaque jeu crée sa propre copie de l'objet. Une imprimante ne peut être ni poussée ni abattue.
* Seules les quatre imprimantes les plus proches ont un écran en direct, à moins de 20 mètres. Les autres restent éteintes.
* Le jeu de chaque joueur reçoit le contenu de toutes les imprimantes pour dessiner leur écran : un client modifié peut donc le lire de loin.
* Jusqu'à une minute d'impression peut être perdue si le serveur plante.
* L'explosion est un effet local dont chaque client applique les dégâts : un client modifié peut donc les éviter.

## Licence

[MIT](LICENSE)
