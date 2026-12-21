#!/bin/bash
# shellcheck shell=dash

# Cores
BLUE='\033[1;34m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
RED='\033[1;31m'
RESET='\033[0m'

REPO="Pryaxis/TShock"
BASE_RAW="https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/TShock"

# Banner MrMoreira Hosting - TShock
show_banner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════════════════╗"
    echo "║                                                                                           ║"
    echo -e "║  ${CYAN}███╗   ███╗${WHITE}██████╗ ${CYAN}███╗   ███╗ ██████╗ ██████╗ ███████╗██╗${WHITE}██████╗ ${CYAN} █████╗ ${BLUE}                  ║"
    echo -e "║  ${CYAN}████╗ ████║${WHITE}██╔══██╗${CYAN}████╗ ████║██╔═══██╗██╔══██╗██╔════╝██║${WHITE}██╔══██╗${CYAN}██╔══██╗${BLUE}                  ║"
    echo -e "║  ${CYAN}██╔████╔██║${WHITE}██████╔╝${CYAN}██╔████╔██║██║   ██║██████╔╝█████╗  ██║${WHITE}██████╔╝${CYAN}███████║${BLUE}                  ║"
    echo -e "║  ${CYAN}██║╚██╔╝██║${WHITE}██╔══██╗${CYAN}██║╚██╔╝██║██║   ██║██╔══██╗██╔══╝  ██║${WHITE}██╔══██╗${CYAN}██╔══██║${BLUE}                  ║"
    echo -e "║  ${CYAN}██║ ╚═╝ ██║${WHITE}██║  ██║${CYAN}██║ ╚═╝ ██║╚██████╔╝██║  ██║███████╗██║${WHITE}██║  ██║${CYAN}██║  ██║${BLUE}                  ║"
    echo -e "║  ${CYAN}╚═╝     ╚═╝${WHITE}╚═╝  ╚═╝${CYAN}╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝╚═╝${WHITE}╚═╝  ╚═╝${CYAN}╚═╝  ╚═╝${BLUE}                  ║"
    echo "║                                                                                           ║"
    echo -e "║                               ${WHITE}H O S T I N G${BLUE}                                            ║"
    echo "║                                                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════════════════════════════════════╣"
    echo "║                                                                                           ║"
    echo -e "║             ${CYAN}████████╗███████╗██╗  ██╗ ██████╗  ██████╗██╗  ██╗${BLUE}                            ║"
    echo -e "║             ${CYAN}╚══██╔══╝██╔════╝██║  ██║██╔═══██╗██╔════╝██║ ██╔╝${BLUE}                            ║"
    echo -e "║             ${CYAN}   ██║   ███████╗███████║██║   ██║██║     █████╔╝ ${BLUE}                            ║"
    echo -e "║             ${CYAN}   ██║   ╚════██║██╔══██║██║   ██║██║     ██╔═██╗ ${BLUE}                            ║"
    echo -e "║             ${CYAN}   ██║   ███████║██║  ██║╚██████╔╝╚██████╗██║  ██╗${BLUE}                            ║"
    echo -e "║             ${CYAN}   ╚═╝   ╚══════╝╚═╝  ╚═╝ ╚═════╝  ╚═════╝╚═╝  ╚═╝${BLUE}                            ║"
    echo "║                                                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════════════════════════════════════╣"
    echo -e "║                        ${WHITE}🌐  https://mrmoreira.com  🌐${BLUE}                                    ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${RESET}"
}

show_banner

# Detecta arquitetura nativa (sem emulação!)
detect_arch() {
    local machine
    machine="$(uname -m)"
    case "${machine}" in
        x86_64|amd64)
            echo "linux-x64"
            ;;
        aarch64|arm64)
            echo "linux-arm64"
            ;;
        armv7l|armv6l|armhf|arm)
            echo "linux-arm"
            ;;
        *)
            echo ""
            ;;
    esac
}

ARCH_ASSET=$(detect_arch)
HOST_ARCH="$(uname -m)"

if [ -z "${ARCH_ASSET}" ]; then
    echo -e "${RED}❌ Arquitetura não suportada pelo TShock: ${HOST_ARCH}${RESET}"
    exit 1
fi

# Loading curto e leve (sem travar boot)
show_loading() {
    local message="$1"
    printf "${CYAN}⠋${RESET} ${WHITE}${message}${RESET}"
    sleep 0.2
    printf "\r${GREEN}✓${RESET} ${WHITE}${message}${RESET}\n"
}

# Busca JSON do release no GitHub salvando em arquivo temporário (evita bugs de echo/escape com JSON grande)
# Retorna o caminho do arquivo JSON em stdout; em caso de falha retorna vazio.
fetch_release_json() {
    local target="$1"
    local out_file="/tmp/tshock_release_$$.json"
    rm -f "${out_file}" 2>/dev/null || true

    local api_url=""
    if [ -z "${target}" ] || [ "${target}" = "latest" ]; then
        api_url="https://api.github.com/repos/${REPO}/releases/latest"
    else
        local tag="${target}"
        case "${tag}" in
            v*) ;;
            *) tag="v${tag}" ;;
        esac
        api_url="https://api.github.com/repos/${REPO}/releases/tags/${tag}"
    fi

    if curl -fsSL --connect-timeout 10 --max-time 25 --retry 2 --retry-delay 2 \
        -H "Accept: application/vnd.github+json" \
        -H "User-Agent: MrEggs-TShock-Installer" \
        "${api_url}" -o "${out_file}" 2>/dev/null && [ -s "${out_file}" ]; then
        echo "${out_file}"
        return 0
    fi

    # Se tag com prefixo "v" falhou, tenta a tag literal
    if [ -n "${target}" ] && [ "${target}" != "latest" ]; then
        if curl -fsSL --connect-timeout 10 --max-time 25 \
            -H "Accept: application/vnd.github+json" \
            -H "User-Agent: MrEggs-TShock-Installer" \
            "https://api.github.com/repos/${REPO}/releases/tags/${target}" -o "${out_file}" 2>/dev/null && [ -s "${out_file}" ]; then
            echo "${out_file}"
            return 0
        fi
    fi

    # Fallback sem API (sem rate-limit do GitHub): descobre a tag pelo redirect de /releases/latest
    if [ -z "${target}" ] || [ "${target}" = "latest" ]; then
        local latest_url latest_tag
        latest_url=$(curl -fsSIL --connect-timeout 10 --max-time 15 -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest" 2>/dev/null)
        latest_tag="${latest_url##*/}"
        if [ -n "${latest_tag}" ] && [ "${latest_tag}" != "latest" ]; then
            # Tenta baixar a lista HTML de assets expandidos ou API da tag
            if curl -fsSL --connect-timeout 10 --max-time 20 "https://github.com/${REPO}/releases/expanded_assets/${latest_tag}" -o "${out_file}.html" 2>/dev/null && [ -s "${out_file}.html" ]; then
                echo "HTML:${latest_tag}:${out_file}.html"
                return 0
            fi
        fi
    fi

    rm -f "${out_file}" 2>/dev/null || true
    return 1
}

# Extrai tag e URL de download nativa a partir do arquivo retornado por fetch_release_json
parse_release_info() {
    local src="$1"
    local arch="$2"

    [ -z "${src}" ] && return 1

    # Modo fallback HTML (sem API / sem rate-limit)
    case "${src}" in
        HTML:*)
            local rest="${src#HTML:}"
            local tag="${rest%%:*}"
            local html_file="${rest#*:}"
            local rel_path
            rel_path=$(grep -oE "/${REPO}/releases/download/[^\"]*${arch}-Release\.zip" "${html_file}" 2>/dev/null | head -1)
            [ -z "${rel_path}" ] && rel_path=$(grep -oE "/${REPO}/releases/download/[^\"]*${arch}[^\"]*\.zip" "${html_file}" 2>/dev/null | head -1)
            rm -f "${html_file}" 2>/dev/null || true
            [ -n "${rel_path}" ] && echo "${tag}|https://github.com${rel_path}"
            return 0
            ;;
    esac

    if [ ! -s "${src}" ]; then
        return 1
    fi

    local tag="" url=""
    if command -v jq >/dev/null 2>&1; then
        tag=$(jq -r '.tag_name // empty' "${src}" 2>/dev/null)
        url=$(jq -r --arg arch "${arch}" '.assets[]? | select(.name | test($arch + "-Release\\.zip$"; "i")) | .browser_download_url' "${src}" 2>/dev/null | head -1)
        if [ -z "${url}" ]; then
            url=$(jq -r --arg arch "${arch}" '.assets[]? | select(.name | test($arch; "i")) | .browser_download_url' "${src}" 2>/dev/null | head -1)
        fi
    elif command -v python3 >/dev/null 2>&1; then
        local py_out
        py_out=$(python3 -c "
import sys, json, re
d = json.load(open(sys.argv[1]))
tag = d.get('tag_name', '')
assets = d.get('assets', [])
arch = sys.argv[2]
url = next((a['browser_download_url'] for a in assets if re.search(arch + r'-Release\.zip$', a['name'], re.I)), '')
if not url:
    url = next((a['browser_download_url'] for a in assets if arch.lower() in a['name'].lower()), '')
print(f'{tag}|{url}')
" "${src}" "${arch}" 2>/dev/null)
        tag="${py_out%%|*}"
        url="${py_out#*|}"
    else
        tag=$(grep -oE '"tag_name"\s*:\s*"[^"]+"' "${src}" 2>/dev/null | head -1 | cut -d'"' -f4)
        url=$(grep -oE "\"browser_download_url\"\s*:\s*\"[^\"]*${arch}[^\"]*\.zip\"" "${src}" 2>/dev/null | head -1 | cut -d'"' -f4)
    fi

    rm -f "${src}" 2>/dev/null || true
    [ -n "${tag}" ] && echo "${tag}|${url}"
}

get_latest_tshock_release() {
    local src
    src=$(fetch_release_json "latest")
    [ -n "${src}" ] && parse_release_info "${src}" "${ARCH_ASSET}"
}

get_installed_version() {
    if [ -f "./logs/tshock_version.txt" ]; then
        head -n 1 ./logs/tshock_version.txt 2>/dev/null | tr -d '[:space:]'
    else
        echo ""
    fi
}

normalize_tag() {
    local v="$1"
    v=$(echo "${v}" | tr -d '[:space:]')
    case "${v}" in
        ""|latest) echo "latest" ;;
        v*) echo "${v}" ;;
        *) echo "v${v}" ;;
    esac
}

# Garante start.sh dinâmico
ensure_dynamic_start_script() {
    cat <<'EOF' >./start.sh
#!/bin/bash
mkdir -p logs
if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/TShock/install.sh" -o /tmp/tshock_install.sh 2>/dev/null && [ -s /tmp/tshock_install.sh ]; then
    cp -f /tmp/tshock_install.sh ./logs/.cached_install.sh 2>/dev/null || true
    bash /tmp/tshock_install.sh | tee logs/terminal.log
elif [ -f "./logs/.cached_install.sh" ]; then
    bash ./logs/.cached_install.sh | tee logs/terminal.log
else
    export TERM=dumb
    export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false
    export LD_LIBRARY_PATH="$(pwd):$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
    exec ./TShock.Server -config serverconfig.txt -noupnp -logpath logs -worldselectpath saves/Worlds
fi
EOF
    chmod +x ./start.sh 2>/dev/null || true
}

# Cria serverconfig.txt padrão caso não exista
ensure_serverconfig() {
    if [ ! -f "./serverconfig.txt" ]; then
        cat <<'EOF' >./serverconfig.txt
||----------------------------------------------------------------||
Note: To change any value go to Startup, and change there!
Notas: Para alterar qualquer valor va para Startup, e altere la!
||----------------------------------------------------------------||
world=
worldpath=
banlist=
port=
upnp=0
||----------------------------------------------------------------||
worldname=
maxplayers=
difficulty=
autocreate=
slowliquids=
npcstream=
seed=
motd=
||----------------------------------------------------------------||
password=
secure=
language=
EOF
    fi
}

# Instala ou atualiza o TShock preservando mundos, configs, banco SQLite e plugins
install_or_update_tshock() {
    local tag="$1"
    local download_url="$2"
    # Usa o disco do servidor (/mnt/server na instalação, /home/container em runtime)
    # em vez de /tmp (tmpfs de 100 MiB no Wings, que lota durante a extração do TShock 6.x!)
    local tmp_dir="$(pwd)/.tshock_tmp"

    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${CYAN}║${RESET}     ${WHITE}🔄  INSTALANDO / ATUALIZANDO TSHOCK (${ARCH_ASSET})${RESET}            ${CYAN}║${RESET}"
    echo -e "${CYAN}║${RESET}     ${CYAN}Versão: ${GREEN}${tag}${RESET}                                            ${CYAN}║${RESET}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    rm -rf "${tmp_dir}" && mkdir -p "${tmp_dir}"

    # Preserva configurações do Pterodactyl e dados do cliente
    [ -f "./serverconfig.txt" ] && cp -f ./serverconfig.txt "${tmp_dir}/serverconfig.txt.bak" 2>/dev/null

    echo -e "${CYAN}⬇${RESET}  ${WHITE}Baixando TShock ${GREEN}${tag}${WHITE} (${CYAN}${ARCH_ASSET}${WHITE})...${RESET}"
    if ! curl -fSL --connect-timeout 10 --max-time 180 --retry 2 --retry-delay 2 "${download_url}" -o "${tmp_dir}/tshock.zip"; then
        echo -e "${RED}❌ Falha ao baixar: ${download_url}${RESET}"
        rm -rf "${tmp_dir}"
        return 1
    fi
    echo -e "${GREEN}✓${RESET}  ${WHITE}Download concluído!${RESET}"

    show_loading "Extraindo pacote..."
    mkdir -p "${tmp_dir}/extracted"
    unzip -oq "${tmp_dir}/tshock.zip" -d "${tmp_dir}/extracted" < /dev/null || {
        echo -e "${RED}❌ Falha ao descompactar tshock.zip${RESET}"
        rm -rf "${tmp_dir}"
        return 1
    }
    rm -f "${tmp_dir}/tshock.zip"

    # TShock 6.x empacota um .tar dentro do .zip; versões antigas vêm direto no .zip
    local inner_tar
    inner_tar=$(find "${tmp_dir}/extracted" -maxdepth 2 -name "*.tar" | head -1)
    if [ -n "${inner_tar}" ]; then
        mkdir -p "${tmp_dir}/payload"
        tar -xf "${inner_tar}" -C "${tmp_dir}/payload" || {
            echo -e "${RED}❌ Falha ao extrair arquivo interno $(basename "${inner_tar}")${RESET}"
            rm -rf "${tmp_dir}"
            return 1
        }
        rm -f "${inner_tar}"
    else
        mv "${tmp_dir}/extracted" "${tmp_dir}/payload"
    fi

    # Nunca sobrescrever saves/, tshock/, ServerPlugins/, logs/, banlist.txt ou serverconfig.txt do cliente
    show_loading "Instalando binários nativos (preservando dados)..."
    mkdir -p saves/Worlds ServerPlugins tshock logs

    # Copia conteúdo sem apagar pastas de dados existentes
    cp -Rf "${tmp_dir}/payload/." ./ 2>/dev/null

    # Restaura serverconfig.txt do cliente/Pterodactyl se já existia
    if [ -f "${tmp_dir}/serverconfig.txt.bak" ]; then
        mv -f "${tmp_dir}/serverconfig.txt.bak" ./serverconfig.txt
    fi
    ensure_serverconfig

    # Limpeza e permissões
    rm -rf "${tmp_dir}"
    rm -f ./TShock.Server.bat ./*.bat 2>/dev/null || true
    [ -f "./TShock.Server" ] && chmod +x ./TShock.Server
    [ -d "./lib64" ] && chmod -R +rx ./lib64 2>/dev/null || true
    [ ! -f "./banlist.txt" ] && touch ./banlist.txt

    echo "${tag}" > ./logs/tshock_version.txt

    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${GREEN}║${RESET}     ${WHITE}✅  TSHOCK ${tag} PRONTO (${ARCH_ASSET})!${RESET}                         ${GREEN}║${RESET}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
    return 0
}

run_launcher() {
    if curl -fsSL --max-time 10 "${BASE_RAW}/launch.sh" -o /tmp/tshock_launch.sh 2>/dev/null && [ -s /tmp/tshock_launch.sh ]; then
        cp -f /tmp/tshock_launch.sh ./logs/.cached_launch.sh 2>/dev/null || true
        exec bash /tmp/tshock_launch.sh
    elif [ -f "./logs/.cached_launch.sh" ]; then
        exec bash ./logs/.cached_launch.sh
    else
        export TERM=dumb
        export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false
        export LD_LIBRARY_PATH="$(pwd):$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
        exec ./TShock.Server -config serverconfig.txt -noupnp -logpath logs -worldselectpath saves/Worlds
    fi
}

# ═══════════════════════════════════════════════════════════════════════════════
# FLUXO PRINCIPAL
# ═══════════════════════════════════════════════════════════════════════════════

# 1. Contexto de instalação inicial do Pterodactyl (/mnt/server)
if [ -d "/mnt/server" ] && [ -w "/mnt/server" ] && [ ! -f "./TShock.Server" ]; then
    echo -e "${BLUE}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${BLUE}║${RESET}     ${WHITE}⚙️  INSTALAÇÃO INICIAL DO TSHOCK${RESET}                          ${BLUE}║${RESET}"
    echo -e "${BLUE}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo -e "  ${WHITE}🧠 Arquitetura nativa: ${GREEN}${HOST_ARCH}${RESET} ${BLUE}(${ARCH_ASSET})${RESET}"

    # Instala dependências apenas se estiverem faltando (evita atraso/log duplicado)
    if command -v apk >/dev/null 2>&1; then
        MISSING_PKGS=""
        for cmd in curl unzip tar jq bash; do
            command -v "${cmd}" >/dev/null 2>&1 || MISSING_PKGS="${MISSING_PKGS} ${cmd}"
        done
        if [ -n "${MISSING_PKGS}" ]; then
            echo -e "  ${CYAN}📦 Instalando dependências:${WHITE}${MISSING_PKGS}${RESET}"
            apk add --no-cache ${MISSING_PKGS} 2>/dev/null || true
        fi
    fi

    cd /mnt/server || exit 1
    mkdir -p logs saves/Worlds ServerPlugins tshock

    TARGET_VER="${TSHOCK_VERSION:-latest}"
    echo -e "  ${CYAN}🔎 Buscando release '${TARGET_VER}' no GitHub (${ARCH_ASSET})...${RESET}"
    RELEASE_SRC=$(fetch_release_json "${TARGET_VER}")
    RELEASE_INFO=$(parse_release_info "${RELEASE_SRC}" "${ARCH_ASSET}")
    RELEASE_TAG="${RELEASE_INFO%%|*}"
    RELEASE_URL="${RELEASE_INFO#*|}"

    if [ -z "${RELEASE_URL}" ]; then
        echo -e "${RED}❌ Não foi possível encontrar build ${ARCH_ASSET} para '${TARGET_VER}'.${RESET}"
        exit 2
    fi
    echo -e "  ${GREEN}✓${RESET} ${WHITE}Release encontrado: ${GREEN}${RELEASE_TAG}${RESET}"

    install_or_update_tshock "${RELEASE_TAG}" "${RELEASE_URL}" || exit 2
    ensure_dynamic_start_script
    exit 0
fi

# 2. Contexto de runtime (servidor já criado)
echo ""
echo -e "${BLUE}╔═══════════════════════════════════════════════════════════════╗${RESET}"
echo -e "${BLUE}║${RESET}     ${WHITE}🎮  TSHOCK SERVER DETECTADO${RESET}                               ${BLUE}║${RESET}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════════╝${RESET}"
echo ""
echo -e "  ${WHITE}🧠 Arquitetura nativa:  ${GREEN}${HOST_ARCH}${RESET} ${BLUE}(${ARCH_ASSET})${RESET}"

# Atualiza start.sh antigo se for cópia estática
if [ -f "./start.sh" ] && grep -q "get_latest_tshock_release" "./start.sh" 2>/dev/null; then
    ensure_dynamic_start_script
fi

INSTALLED_VER=$(get_installed_version)
TARGET_NORM=$(normalize_tag "${TSHOCK_VERSION:-latest}")

# Se binário principal não existe, instala/repara automaticamente
if [ ! -f "./TShock.Server" ] && [ ! -f "./TShock.Launcher.dll" ] && [ ! -f "./TShock.Server.dll" ]; then
    echo -e "  ${YELLOW}⚠️  Binários do TShock ausentes! Reparando automaticamente...${RESET}"
    RELEASE_JSON=$(fetch_release_json "${TARGET_NORM}")
    RELEASE_INFO=$(parse_release_info "${RELEASE_JSON}" "${ARCH_ASSET}")
    RELEASE_TAG="${RELEASE_INFO%%|*}"
    RELEASE_URL="${RELEASE_INFO#*|}"
    if [ -z "${RELEASE_URL}" ]; then
        echo -e "${RED}❌ Não foi possível obter o download do TShock para ${ARCH_ASSET}.${RESET}"
        exit 1
    fi
    install_or_update_tshock "${RELEASE_TAG}" "${RELEASE_URL}" || exit 1
    show_loading "Iniciando TShock..."
    run_launcher
fi

echo -e "  ${WHITE}📦 Versão instalada:    ${CYAN}${INSTALLED_VER:-Desconhecida}${RESET}"

# CASO 1: AUTO_UPDATE ativado → sempre mantém no último release
if [ "${AUTO_UPDATE}" = "1" ] || [ "${AUTO_UPDATE}" = "true" ]; then
    LATEST_INFO=$(get_latest_tshock_release)
    LATEST_TAG="${LATEST_INFO%%|*}"
    LATEST_URL="${LATEST_INFO#*|}"
    echo -e "  ${WHITE}🆕 Versão mais recente: ${GREEN}${LATEST_TAG:-Indisponível}${RESET}"
    echo ""
    if [ -n "${LATEST_TAG}" ] && [ -n "${LATEST_URL}" ] && [ "${INSTALLED_VER}" != "${LATEST_TAG}" ]; then
        echo -e "  ${YELLOW}⚠️  Nova versão encontrada! Atualizando automaticamente...${RESET}"
        install_or_update_tshock "${LATEST_TAG}" "${LATEST_URL}"
    else
        echo -e "  ${GREEN}✅ Servidor já está na versão mais recente!${RESET}"
    fi
    echo ""
    run_launcher

# CASO 2: Versão específica definida no painel diferente da instalada
elif [ "${TARGET_NORM}" != "latest" ] && [ "${TARGET_NORM}" != "${INSTALLED_VER}" ]; then
    echo -e "  ${WHITE}🎯 Versão no painel:    ${YELLOW}${TARGET_NORM}${RESET}"
    echo ""
    echo -e "  ${YELLOW}⚠️  Aplicando versão definida no painel...${RESET}"
    RELEASE_JSON=$(fetch_release_json "${TARGET_NORM}")
    RELEASE_INFO=$(parse_release_info "${RELEASE_JSON}" "${ARCH_ASSET}")
    RELEASE_TAG="${RELEASE_INFO%%|*}"
    RELEASE_URL="${RELEASE_INFO#*|}"
    if [ -n "${RELEASE_URL}" ]; then
        install_or_update_tshock "${RELEASE_TAG}" "${RELEASE_URL}"
    else
        echo -e "  ${RED}❌ Release '${TARGET_NORM}' não encontrado para ${ARCH_ASSET}. Iniciando versão atual...${RESET}"
    fi
    echo ""
    run_launcher

# CASO 3: Boot rápido normal
else
    LATEST_INFO=$(get_latest_tshock_release)
    LATEST_TAG="${LATEST_INFO%%|*}"
    if [ -n "${LATEST_TAG}" ]; then
        echo -e "  ${WHITE}🆕 Versão mais recente: ${GREEN}${LATEST_TAG}${RESET}"
        if [ -n "${INSTALLED_VER}" ] && [ "${INSTALLED_VER}" != "${LATEST_TAG}" ]; then
            echo -e "  ${YELLOW}💡 Atualização disponível (${LATEST_TAG})! Ative 'Atualização Automática' na aba Startup.${RESET}"
        else
            echo -e "  ${GREEN}✅ Servidor está na versão mais recente!${RESET}"
        fi
    fi
    echo ""
    echo -e "  ${CYAN}ℹ️  Iniciando servidor TShock nativo...${RESET}"
    echo ""
    run_launcher
fi
