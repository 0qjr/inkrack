# inkrack

A FiveM money printer that prints dirty cash, heats up, can be upgraded, robbed and smashed.

[Version française](README.fr.md)

[![Animated render of the printer: the sheet of notes runs over the rollers and falls into the tray](docs/printer.gif)](docs/printer.mp4)

[Watch the 20 second video](docs/printer.mp4): a bare printer gets its paper, then its ink, and starts printing.

A printer is an item you place on the ground. It needs paper and ink to run, heats up while it prints, and explodes with the money inside if nobody cools it.

* **Live screen.** The screen on the machine shows the same amount as the menu, at the same moment. It turns orange, then red, when the printer heats up.
* **Visible supplies.** A new printer is bare. The paper roll and the cartridge appear when a player loads them, and the roll shrinks until it is gone.
* **Moving parts.** The sheet of notes, the rollers and the fan follow the printing speed, and the stack in the tray grows with the cash.
* **Risk.** A running printer makes noise. Other players can find it, empty it or destroy it.

| New, without paper or ink | Printing |
|---|---|
| ![Bare printer with an empty spindle and a grey screen](docs/printer-new.webp) | ![Printer running with a blue screen and notes in the tray](docs/printer-running.webp) |

| Sheet of notes | Running hot |
|---|---|
| ![Close view of the sheet of notes going into the cutter](docs/printer-sheet.webp) | ![Close view of the screen, orange because the printer is hot](docs/printer-hot.webp) |

These images and the video are renders of the model files included in `stream`. This is the menu:

![Menu with the cash, the paper, ink and heat levels and the upgrades](docs/panel.en.png)

## Installation

You need a server with OneSync, a MySQL or MariaDB database, and these resources: [ox_lib](https://github.com/overextended/ox), [oxmysql](https://github.com/overextended/oxmysql), [ox_target](https://github.com/overextended/ox_target) and [ox_inventory](https://github.com/overextended/ox_inventory). No framework is called directly: money is handled as items.

1. Put this folder in your `resources` folder and keep the name `inkrack`, because the item calls it by that name.
2. Run `sql/install.sql` in your database.
3. Copy the four PNG files of `install` to `ox_inventory/web/images`.
4. Add these items to `ox_inventory/data/items.lua`:

```lua
['money_printer'] = {
    label = 'Money printer',
    weight = 8000,
    stack = false,
    client = { image = 'money_printer.png', export = 'inkrack.usePrinter' },
},
['printer_ink'] = {
    label = 'Ink cartridge',
    weight = 500,
    client = { image = 'printer_ink.png' },
},
['printer_paper'] = {
    label = 'Paper roll',
    weight = 1000,
    client = { image = 'printer_paper.png' },
},
['printer_coolant'] = {
    label = 'Printer coolant',
    weight = 700,
    client = { image = 'printer_coolant.png' },
},
```

5. Start it after its dependencies in `server.cfg`:

```cfg
ensure oxmysql
ensure ox_lib
ensure ox_target
ensure ox_inventory
ensure inkrack
```

## Usage

### First printer

Give yourself what you need with the ox_inventory command, where `1` is your player id:

```
/giveitem 1 money_printer 1
/giveitem 1 printer_coolant 5
/giveitem 1 printer_ink 5
/giveitem 1 printer_paper 5
```

1. Use the printer in your inventory, aim at a flat spot, turn it with the scroll wheel and press `E`.
2. Target the printer to open its panel, then load paper and ink. A new printer is empty and does not start without both.
3. Target it again to take the cash, cool it or smash it.

### Actions

| Action | Who can do it | Cost |
|---|---|---|
| Collect the cash | Anyone nearby, or only the owner if theft is disabled | None |
| Cool it down | Anyone nearby | One coolant |
| Change the ink | Anyone nearby | One cartridge |
| Load paper | Anyone nearby | One roll |
| Upgrade it | Owner | Cash |
| Pick it up | Owner, once the tray is empty | None |
| Smash it | Anyone nearby | Eight seconds |

### Rates

With the default settings, a printer earns 40 per minute, explodes after 25 minutes without cooling, uses a paper roll in 31 minutes and a cartridge in 40 minutes. It stops without paper or ink. Its paper, ink, heat and upgrades stay on the item when you pick it up.

A printer only runs while its owner is connected. Printers and their content are saved every minute and when the resource stops.

### Where players find the items

The resource does not hand out the items and creates no pickup point: each server decides where players find the printer, the paper, the ink and the coolant. To sell them, add them to a shop in `ox_inventory/data/shops.lua`.

## Configuration

Everything is in `config.lua`.

| Setting | Default | Role |
|---|---|---|
| `model` | `inkrack_printer` | Object placed on the ground. Moving parts only appear on the included model |
| `items` | See the file | Item names, reward and payment |
| `printersPerPlayer` | 2 | Printers one player can run |
| `allowTheft` | `true` | Lets other players collect the cash |
| `smashSeconds` | 8 | Time needed to destroy a printer |
| `distances` | See the file | Placing, using, spacing, display, animation and sound, in metres |
| `machine` | See the file | Cash, tray, heat, ink and paper rates, per minute |
| `upgrades` | Three levels each | Price of each level and its effect |
| `explosion` | 3 metres, 40 damage | Radius and damage |

The language follows ox_lib. English and French are included:

```cfg
setr ox:locale fr
```

## How it is protected

The server computes the cash, heat, ink and paper from the elapsed time. The client repeats the same calculation, but only to draw the screen, and only sends the name of an action. For each action the server checks the distance, the player's health, the owner and the items, and limits the rate.

## Tests

The calculations and the server file run outside the game with Lua 5.4:

```
$ lua5.4 tests/run.lua
55 passed, 0 failed
```

## Known limits

* The owner is the `license` identifier, so all the characters of one account share their printers and their limit.
* Printers can only be used in the default routing bucket. They cannot be placed in instanced interiors.
* Each game creates its own copy of the object. A printer cannot be pushed or shot.
* Only the four closest printers show a live screen, within 20 metres. The others stay dark.
* The game of every player receives the content of each printer to draw its screen, so a modified client can read it from far away.
* Up to one minute of printing can be lost if the server crashes.
* The explosion is a local effect with damage applied by each client, so a modified client can avoid the damage.

## License

[MIT](LICENSE)
