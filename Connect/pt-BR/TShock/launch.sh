#!/bin/bash
# shellcheck shell=dash

# Fix: TERM=dumb evita problemas de leitura de terminfo em containers minimalistas
export TERM=dumb
# Garante suporte completo a idiomas/acentos (pt-BR, en-US, etc.) no runtime .NET
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false
# Otimizações leves de runtime .NET para servidores de jogo (baixa latência de GC e menos RAM parada)
export DOTNET_gcServer=0
export DOTNET_GCHeapHardLimitPercent=80
# Expõe bibliotecas nativas locais se existirem
export LD_LIBRARY_PATH="$(pwd):$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"

# Atualiza automaticamente start.sh antigos (cópia estática) para o bootstrapper dinâmico
if [ -f "./start.sh" ] && grep -q "get_latest_tshock_release" "./start.sh" 2>/dev/null; then
    if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/TShock/start.sh" -o /tmp/tshock_start_new.sh 2>/dev/null && [ -s /tmp/tshock_start_new.sh ]; then
        cp -f /tmp/tshock_start_new.sh ./start.sh 2>/dev/null && chmod +x ./start.sh 2>/dev/null || true
    fi
    rm -f /tmp/tshock_start_new.sh 2>/dev/null || true
fi

# Garante diretórios essenciais
mkdir -p logs saves/Worlds ServerPlugins tshock
[ ! -f "./banlist.txt" ] && touch ./banlist.txt

# Garante permissão de execução nos binários nativos e libs
if [ -d "./lib64" ]; then
    chmod -R +rx ./lib64 2>/dev/null || true
fi
[ -f "./TShock.Server" ] && chmod +x ./TShock.Server 2>/dev/null || true

# Args padrão: -noupnp silencia o aviso inofensivo de UPnP em VPS/containers Pterodactyl
LAUNCH_ARGS="-config serverconfig.txt -noupnp -logpath logs -worldselectpath saves/Worlds"

# Em ARM64, caso algum build futuro traga libGNS_Wrapper.so apenas x86_64, desativa GNS automaticamente
if [ -f "./lib64/libGNS_Wrapper.so" ] && [ "$(uname -m)" != "x86_64" ]; then
    echo "ℹ️  [ARM64] Arquitetura $(uname -m) detectada: iniciando com -nogns (modo TCP nativo)."
    LAUNCH_ARGS="${LAUNCH_ARGS} -nogns"
fi

# Permite passar flags extras pela variável EXTRA_ARGS do painel
if [ -n "${EXTRA_ARGS}" ]; then
    LAUNCH_ARGS="${LAUNCH_ARGS} ${EXTRA_ARGS}"
fi

# Execução nativa direta (sem emulação / sem Mono / sem processo pai extra)
if [ -x "./TShock.Server" ]; then
    # shellcheck disable=SC2086
    exec ./TShock.Server ${LAUNCH_ARGS}
elif [ -f "./TShock.Launcher.dll" ]; then
    # shellcheck disable=SC2086
    exec dotnet ./TShock.Launcher.dll ${LAUNCH_ARGS}
elif [ -f "./TShock.Server.dll" ]; then
    # shellcheck disable=SC2086
    exec dotnet ./TShock.Server.dll ${LAUNCH_ARGS}
else
    echo "❌ ERRO: Binário do TShock (TShock.Server) não encontrado!"
    exit 1
fi
