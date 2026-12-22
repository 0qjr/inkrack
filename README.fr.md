# inkrack

Une imprimante à billets pour FiveM qui produit de l'argent sale, chauffe, s'améliore, se vole et se détruit.

[English version](README.md)

[![Rendu animé de l'imprimante : la feuille de billets défile sur les rouleaux et tombe dans le bac](docs/printer.gif)](docs/printer.mp4)

[Voir la vidéo de 13 secondes](docs/printer.mp4) : une imprimante nue reçoit son papier, puis son encre, et se met à imprimer.

L'imprimante est un objet que l'on pose au sol. Il lui faut du papier et de l'encre pour tourner, elle chauffe en imprimant, et elle explose avec l'argent dedans si personne ne la refroidit.

* **Écran en direct.** L'écran de la machine montre le même montant que le menu, au même moment. Il passe à l'orange, puis au rouge, quand l'imprimante chauffe.
* **Consommables visibles.** Une imprimante neuve est nue. Le rouleau et la cartouche apparaissent quand un joueur les met, et le rouleau diminue jusqu'à disparaître.
* **Pièces mobiles.** La feuille de billets, les rouleaux et le ventilateur suivent la vitesse d'impression, et la pile du bac monte avec l'argent.
* **Du risque.** Une imprimante qui tourne fait du bruit. Les autres joueurs peuvent la trouver, la vider ou la détruire.

| Neuve, sans papier ni encre | En marche |
|---|---|
| ![Imprimante nue avec un axe vide et un écran gris](docs/printer-new.webp) | ![Imprimante en marche avec un écran bleu et des billets dans le bac](docs/printer-running.webp) |

| Feuille de billets | En chauffe |
|---|---|
| ![Vue rapprochée de la feuille de billets qui entre dans la coupe](docs/printer-sheet.webp) | ![Vue rapprochée de l'écran, orange car l'imprimante chauffe](docs/printer-hot.webp) |

Ces images et la vidéo sont des rendus des modèles fournis dans `stream`. Voici le menu :

![Menu avec l'argent, les niveaux de papier, d'encre et de chaleur, et les améliorations](docs/panel.fr.png)

## Installation

Il faut un serveur avec OneSync, une base MySQL ou MariaDB, et ces ressources : [ox_lib](https://github.com/overextended/ox), [oxmysql](https://github.com/overextended/oxmysql), [ox_target](https://github.com/overextended/ox_target) et [ox_inventory](https://github.com/overextended/ox_inventory). Aucun framework n'est appelé directement : l'argent est géré sous forme d'objets.

1. Placez ce dossier dans `resources` en gardant le nom `inkrack`, car l'objet l'appelle par ce nom.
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

### Première imprimante

Donnez vous le nécessaire avec la commande d'ox_inventory, où `1` est votre identifiant de joueur :

```
/giveitem 1 money_printer 1
/giveitem 1 printer_coolant 5
/giveitem 1 printer_ink 5
/giveitem 1 printer_paper 5
```

1. Utilisez l'imprimante depuis l'inventaire, visez un endroit plat, tournez la avec la molette et appuyez sur `E`.
2. Ciblez l'imprimante pour ouvrir son panneau, puis mettez du papier et de l'encre. Une imprimante neuve est vide et ne démarre pas sans les deux.
3. Ciblez la de nouveau pour prendre l'argent, la refroidir ou la détruire.

### Actions

| Action | Qui peut la faire | Coût |
|---|---|---|
| Récupérer l'argent | Toute personne proche, ou seulement le propriétaire si le vol est désactivé | Aucun |
| Refroidir | Toute personne proche | Un liquide de refroidissement |
| Changer l'encre | Toute personne proche | Une cartouche |
| Mettre du papier | Toute personne proche | Un rouleau |
| Améliorer | Propriétaire | Argent liquide |
| Ranger | Propriétaire, une fois le bac vide | Aucun |
| Détruire | Toute personne proche | Huit secondes |

### Rythme

Avec les réglages par défaut, une imprimante rapporte 40 par minute, explose après 25 minutes sans refroidissement, vide un rouleau de papier en 31 minutes et une cartouche en 40 minutes. Sans papier ou sans encre, elle s'arrête. Le papier, l'encre, la chaleur et les améliorations restent sur l'objet quand on la range.

Une imprimante ne tourne que si son propriétaire est connecté. Les imprimantes et leur contenu sont enregistrés chaque minute et à l'arrêt de la ressource.

### Où trouver les objets

La ressource ne distribue pas les objets et ne crée aucun point de récupération : chaque serveur choisit où les joueurs trouvent l'imprimante, le papier, l'encre et le liquide. Pour les vendre, ajoutez les à un magasin dans `ox_inventory/data/shops.lua`.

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
