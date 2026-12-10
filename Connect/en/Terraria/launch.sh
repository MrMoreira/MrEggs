#!/bin/bash
# shellcheck shell=dash

export TERM=dumb
export MONO_IOMAP=all
export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"

if [ -d "./lib64" ]; then
    chmod -R +rx ./lib64 2>/dev/null || true
fi

if [ "${TERRARIA_VERSION}" = "1.4.4" ] || [ "${TERRARIA_VERSION}" = "144" ]; then
    if [ "${FAKETIME}" = "1" ] && [ -f "/usr/lib/faketime/libfaketime.so.1" ]; then
        exec env LD_PRELOAD=/usr/lib/faketime/libfaketime.so.1 FAKETIME="$ANO_DIA" mono --server --gc=sgen -O=all ./TerrariaServer.exe -ip 0.0.0.0 -port {{SERVER_PORT}} -maxplayers {{MAX_PLAYERS}} -difficulty {{DIFFICULTY}} -pass {{PASSWORD}} -motd {{MOTD}} -world /home/container/.local/share/Terraria/Worlds/{{WORLD_NAME}}.wld -autocreate {{WORLD_SIZE}} -banlist /home/container/banlist.txt -worldname {{WORLD_NAME}} -secure {{SECURE}} -seed {{SEED}}
    else
        exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -ip 0.0.0.0 -port {{SERVER_PORT}} -maxplayers {{MAX_PLAYERS}} -difficulty {{DIFFICULTY}} -pass {{PASSWORD}} -motd {{MOTD}} -world /home/container/.local/share/Terraria/Worlds/{{WORLD_NAME}}.wld -autocreate {{WORLD_SIZE}} -banlist /home/container/banlist.txt -worldname {{WORLD_NAME}} -secure {{SECURE}} -seed {{SEED}}
    fi
else
    if [ "${FAKETIME}" = "1" ] && [ -f "/usr/lib/faketime/libfaketime.so.1" ]; then
        exec env LD_PRELOAD=/usr/lib/faketime/libfaketime.so.1 FAKETIME="$ANO_DIA" mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt
    else
        exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt
    fi
fi
