#!/bin/bash
# shellcheck shell=dash

# Fix: Mono TermInfoReader tem limite de 4KB e falha com xterm-256color (~10KB).
# TERM=dumb não possui ficheiro terminfo, então o Mono não tenta lê-lo.
# É a solução definitiva para o crash "File must be smaller than 4K" em containers Alpine.
export TERM=dumb
export MONO_IOMAP=all

# Fix Terraria 1.4.6+: expõe ./lib64 para o Mono carregar libGNS_Wrapper.so (Crossplay / GameNetworkingSockets)
# e suas dependências nativas (libprotobuf, libssl.so.1.1, libcrypto.so.1.1).
export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"

# Atualiza automaticamente start.sh antigos (que tinham cópia estática do install.sh) para o bootstrapper dinâmico
if [ -f "./start.sh" ] && grep -q "get_latest_version" "./start.sh" 2>/dev/null; then
    if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/Terraria/start.sh" -o /tmp/terraria_start_new.sh 2>/dev/null && [ -s /tmp/terraria_start_new.sh ]; then
        cp -f /tmp/terraria_start_new.sh ./start.sh 2>/dev/null && chmod +x ./start.sh 2>/dev/null || true
    fi
    rm -f /tmp/terraria_start_new.sh 2>/dev/null || true
fi

# Auto-reparo da pasta lib64 caso esteja faltando em servidores Terraria 1.4.6+ já instalados
INSTALLED_VER=""
if [ -f "./logs/run.log" ]; then
    INSTALLED_VER=$(grep "Versão Limpa:" ./logs/run.log 2>/dev/null | tail -1 | awk '{print $NF}')
fi
if [ -z "${INSTALLED_VER}" ] && [ -f "./changelog.txt" ]; then
    INSTALLED_VER=$(head -n 1 ./changelog.txt 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 | sed 's/\.//g')
fi

if [ -n "${INSTALLED_VER}" ] && [ "${INSTALLED_VER:0:3}" -ge 146 ] 2>/dev/null && [ ! -f "./lib64/libGNS_Wrapper.so" ]; then
    echo "🔧 Pasta lib64 (GNS_Wrapper) ausente para Terraria ${INSTALLED_VER}. Reparando automaticamente..."
    REPAIR_URL="https://terraria.org/api/download/pc-dedicated-server/terraria-server-${INSTALLED_VER}.zip"
    if curl -fsSL "${REPAIR_URL}" -o /tmp/terraria-lib-repair.zip 2>/dev/null; then
        unzip -oq /tmp/terraria-lib-repair.zip "${INSTALLED_VER}/Linux/lib64/*" -d /tmp/terraria_repair_extract 2>/dev/null
        if [ -d "/tmp/terraria_repair_extract/${INSTALLED_VER}/Linux/lib64" ]; then
            mkdir -p ./lib64
            cp -Rf /tmp/terraria_repair_extract/${INSTALLED_VER}/Linux/lib64/* ./lib64/ 2>/dev/null
        fi
    fi
    rm -rf /tmp/terraria-lib-repair.zip /tmp/terraria_repair_extract 2>/dev/null || true
fi

if [ -d "./lib64" ]; then
    chmod -R +rx ./lib64 2>/dev/null || true
fi

# Desativa UPnP por padrão em containers/VPS (a porta já é aberta pelo Pterodactyl/Node),
# evitando o aviso falso "Automatic port forwarding failed" / "O redirecionamento automático de portas falhou".
EXTRA_ARGS="-noupnp"

# Compatibilidade automática para Terraria 1.4.6+ (libGNS_Wrapper.so oficial é apenas x86_64 + glibc).
# Em servidores ARM64 (aarch64) ou containers Alpine (musl), passa -nogns automaticamente para
# desativar o GNS nativo e rodar 100% via TcpListener nativo do Mono sem crashar.
if [ -f "./lib64/libGNS_Wrapper.so" ]; then
    if [ "$(uname -m)" != "x86_64" ]; then
        echo "ℹ️  [ARM64] Arquitetura $(uname -m) detectada: iniciando com -nogns (modo TCP nativo)."
        EXTRA_ARGS="${EXTRA_ARGS} -nogns"
    elif [ -f "/etc/alpine-release" ] && [ ! -e "/lib64/ld-linux-x86-64.so.2" ] && [ ! -e "/lib/ld-linux-x86-64.so.2" ]; then
        echo "⚠️  [AVISO] Container Alpine (musl) detectado: iniciando com -nogns (modo TCP)."
        echo "👉 Para ativar GNS/UDP no x86_64, troque a Docker Image na aba Startup para: ghcr.io/pterodactyl/yolks:mono_latest"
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
