#!/bin/bash
# shellcheck shell=dash

export TERM=dumb
export MONO_IOMAP=all
export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"

if [ -d "./lib64" ]; then
    chmod -R +rx ./lib64 2>/dev/null || true
fi

# Disable UPnP by default in containers/VPS (ports are already forwarded by Pterodactyl/Node)
EXTRA_ARGS="-noupnp"
if [ -f "./lib64/libGNS_Wrapper.so" ]; then
    if [ "$(uname -m)" != "x86_64" ]; then
        echo "ℹ️  [ARM64] Architecture $(uname -m) detected: starting with -nogns (native TCP mode)."
        EXTRA_ARGS="${EXTRA_ARGS} -nogns"
    elif [ -f "/etc/alpine-release" ] && [ ! -e "/lib64/ld-linux-x86-64.so.2" ] && [ ! -e "/lib/ld-linux-x86-64.so.2" ]; then
        echo "⚠️  [WARNING] Alpine (musl) container detected: starting with -nogns (TCP mode)."
        EXTRA_ARGS="${EXTRA_ARGS} -nogns"
    fi
fi

if [ "${TERRARIA_VERSION}" = "1.4.4" ] || [ "${TERRARIA_VERSION}" = "144" ]; then
    if [ "${FAKETIME}" = "1" ] && [ -f "/usr/lib/faketime/libfaketime.so.1" ]; then
        exec env LD_PRELOAD=/usr/lib/faketime/libfaketime.so.1 FAKETIME="$ANO_DIA" mono --server --gc=sgen -O=all ./TerrariaServer.exe -ip 0.0.0.0 -port {{SERVER_PORT}} -maxplayers {{MAX_PLAYERS}} -difficulty {{DIFFICULTY}} -pass {{PASSWORD}} -motd {{MOTD}} -world /home/container/.local/share/Terraria/Worlds/{{WORLD_NAME}}.wld -autocreate {{WORLD_SIZE}} -banlist /home/container/banlist.txt -worldname {{WORLD_NAME}} -secure {{SECURE}} -seed {{SEED}}
    else
        exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -ip 0.0.0.0 -port {{SERVER_PORT}} -maxplayers {{MAX_PLAYERS}} -difficulty {{DIFFICULTY}} -pass {{PASSWORD}} -motd {{MOTD}} -world /home/container/.local/share/Terraria/Worlds/{{WORLD_NAME}}.wld -autocreate {{WORLD_SIZE}} -banlist /home/container/banlist.txt -worldname {{WORLD_NAME}} -secure {{SECURE}} -seed {{SEED}}
    fi
else
    if [ "${FAKETIME}" = "1" ] && [ -f "/usr/lib/faketime/libfaketime.so.1" ]; then
        exec env LD_PRELOAD=/usr/lib/faketime/libfaketime.so.1 FAKETIME="$ANO_DIA" mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt ${EXTRA_ARGS}
    else
        exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt ${EXTRA_ARGS}
    fi
fi
