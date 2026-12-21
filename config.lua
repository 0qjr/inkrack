return {
    model = 'inkrack_printer',
    items = {
        printer = 'money_printer',
        ink = 'printer_ink',
        coolant = 'printer_coolant',
        reward = 'black_money',
        payment = 'money',
    },
    printersPerPlayer = 2,
    allowTheft = true,
    smashSeconds = 8,
    distances = {
        place = 4.0,
        use = 2.5,
        spacing = 1.0,
        visible = 60.0,
        animated = 30.0,
        sound = 15.0,
    },
    machine = {
        cashPerMinute = 40,
        capacity = 1500,
        heatPerMinute = 4,
        idleCoolingPerMinute = 6,
        inkPerMinute = 2.5,
        coolantEffect = 50,
    },
    upgrades = {
        speed = { prices = { 2500, 5000, 9000 }, effect = 0.35, extraHeat = 0.15 },
        cooling = { prices = { 2000, 4000, 7000 }, effect = 0.2 },
        capacity = { prices = { 1500, 3000, 6000 }, effect = 0.5 },
        silencer = { prices = { 1000, 2000, 4000 }, effect = 0.25 },
    },
    explosion = {
        radius = 3.0,
        damage = 40,
    },
}
