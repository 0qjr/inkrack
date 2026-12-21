fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'inkrack'
author '0qjr'
description 'Money printers that heat up, can be upgraded, robbed and smashed'
version '0.1.0'
repository 'https://github.com/0qjr/inkrack'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    'client/effects.lua',
    'client/placement.lua',
    'client/panel.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

ui_page 'web/index.html'

files {
    'config.lua',
    'locales/*.json',
    'web/index.html',
    'web/style.css',
    'web/app.js',
}

dependencies {
    '/server:7290',
    '/onesync',
    'ox_lib',
    'oxmysql',
    'ox_target',
    'ox_inventory',
}
