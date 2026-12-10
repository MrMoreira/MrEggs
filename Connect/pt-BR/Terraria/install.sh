#!/bin/bash
# shellcheck shell=dash

# Cores
BLUE='\033[1;34m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
RESET='\033[0m'

# Banner MrMoreira Hosting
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
    echo -e "║        ${CYAN}████████╗███████╗██████╗ ██████╗  █████╗ ██████╗ ██╗ █████╗ ${BLUE}                      ║"
    echo -e "║        ${CYAN}╚══██╔══╝██╔════╝██╔══██╗██╔══██╗██╔══██╗██╔══██╗██║██╔══██╗${BLUE}                      ║"
    echo -e "║        ${CYAN}   ██║   █████╗  ██████╔╝██████╔╝███████║██████╔╝██║███████║${BLUE}                      ║"
    echo -e "║        ${CYAN}   ██║   ██╔══╝  ██╔══██╗██╔══██╗██╔══██║██╔══██╗██║██╔══██║${BLUE}                      ║"
    echo -e "║        ${CYAN}   ██║   ███████╗██║  ██║██║  ██║██║  ██║██║  ██║██║██║  ██║${BLUE}                      ║"
    echo -e "║        ${CYAN}   ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚═╝  ╚═╝${BLUE}                      ║"
    echo "║                                                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════════════════════════════════════╣"
    echo -e "║                        ${WHITE}🌐  https://mrmoreira.com  🌐${BLUE}                                    ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${RESET}"
}

show_banner

# Detecta o diretório de trabalho (instalação vs runtime)
if [ -d "/mnt/server" ]; then
    WORK_DIR="/mnt/server"
else
    WORK_DIR="/home/container"
fi

# Cores adicionais
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
RED='\033[1;31m'

# Cache temporário por execução para não repetir requisições HTTP
LATEST_CACHE_FILE="/tmp/.terraria_latest_ver_$$"
rm -f "${LATEST_CACHE_FILE}" 2>/dev/null || true

# Função para formatar versão (1462 → 1.4.6.2)
format_version() {
    local ver="$1"
    if [ ${#ver} -eq 4 ]; then
        # 1462 → 1.4.6.2
        echo "${ver:0:1}.${ver:1:1}.${ver:2:1}.${ver:3:1}"
    elif [ ${#ver} -eq 3 ]; then
        # 146 → 1.4.6
        echo "${ver:0:1}.${ver:1:1}.${ver:2:1}"
    elif [ ${#ver} -eq 5 ]; then
        # 14481 → 1.4.4.8.1
        echo "${ver:0:1}.${ver:1:1}.${ver:2:1}.${ver:3:1}.${ver:4:1}"
    else
        echo "$ver"
    fi
}

# Converte versão limpa para inteiro comparável de 5 dígitos (146 → 14600, 1458 → 14580, 1462 → 14620)
version_to_num() {
    local v="$1"
    case "${#v}" in
        3) echo "${v}00" ;;
        4) echo "${v}0" ;;
        5) echo "${v}" ;;
        *) echo "0" ;;
    esac
}

# Verifica na API oficial do Terraria se um pacote de versão existe
probe_terraria_api() {
    local ver="$1"
    curl --output /dev/null --silent --head --fail --max-time 4 \
        "https://terraria.org/api/download/pc-dedicated-server/terraria-server-${ver}.zip" 2>/dev/null
}

# Resolve variações de nomenclatura da Re-Logic (ex: 1.4.6.0 [1460] → 146, ou 1.4.5 [145] → 1450)
resolve_version_code() {
    local clean="$1"
    if probe_terraria_api "${clean}"; then
        echo "${clean}"
        return 0
    fi
    if [ ${#clean} -eq 4 ] && [ "${clean:3:1}" = "0" ]; then
        local short="${clean:0:3}"
        if probe_terraria_api "${short}"; then
            echo "${short}"
            return 0
        fi
    elif [ ${#clean} -eq 3 ]; then
        local padded="${clean}0"
        if probe_terraria_api "${padded}"; then
            echo "${padded}"
            return 0
        fi
    fi
    echo "${clean}"
    return 1
}

# Função de loading animado
show_loading() {
    local message="$1"
    local duration="${2:-2}"
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    local end=$((SECONDS + duration))

    while [ $SECONDS -lt $end ]; do
        i=$(( (i+1) % ${#spin} ))
        printf "\r${CYAN}${spin:$i:1}${RESET} ${WHITE}${message}${RESET}"
        sleep 0.1
    done
    printf "\r${GREEN}✓${RESET} ${WHITE}${message}${RESET}\n"
}

# Função para barra de progresso
show_progress() {
    local current="$1"
    local total="$2"
    local message="$3"
    local percent=$((current * 100 / total))
    local filled=$((percent / 5))
    local empty=$((20 - filled))

    printf "\r${CYAN}[${GREEN}"
    printf "%${filled}s" '' | tr ' ' '█'
    printf "${BLUE}"
    printf "%${empty}s" '' | tr ' ' '░'
    printf "${CYAN}]${RESET} ${WHITE}${percent}%% - ${message}${RESET}"
}

# Obtém a versão instalada atualmente (run.log com fallback para changelog.txt)
get_installed_version() {
    local ver=""
    if [ -f "./logs/run.log" ]; then
        ver=$(grep "Versão Limpa:" ./logs/run.log 2>/dev/null | tail -1 | awk '{print $NF}')
    fi
    if [ -z "${ver}" ] && [ -f "./changelog.txt" ]; then
        local raw_ver
        raw_ver=$(head -n 1 ./changelog.txt 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 | sed 's/\.//g')
        if [ -n "${raw_ver}" ]; then
            # Normaliza caso changelog diga 1.4.6 (146) ou 1.4.6.2 (1462)
            ver="${raw_ver}"
        fi
    fi
    echo "${ver}"
}

# Descobre dinamicamente a versão mais recente (Wiki.gg + avanço automático direto na API oficial terraria.org)
# Nunca fica travada em versões antigas nem depende de atualizar lista manual no script!
get_latest_version() {
    if [ -s "${LATEST_CACHE_FILE}" ]; then
        cat "${LATEST_CACHE_FILE}"
        return 0
    fi

    local base_ver=""

    # 1. Consulta versão base conhecida no Wiki oficial (terraria.wiki.gg)
    local wiki_page
    wiki_page=$(curl -sSL --max-time 6 "https://terraria.wiki.gg/wiki/Server" 2>/dev/null)
    if [ -n "${wiki_page}" ]; then
        base_ver=$(echo "${wiki_page}" | grep -oE 'https://terraria\.org/api/download/pc-dedicated-server/terraria-server-[0-9]+\.zip' | head -1 | grep -oE '[0-9]+\.zip' | sed 's/\.zip//')
    fi

    # 2. Fallback para Fandom caso wiki.gg falhe
    if [ -z "${base_ver}" ]; then
        local fandom_page
        fandom_page=$(curl -sSL --max-time 6 "https://terraria.fandom.com/wiki/Server" 2>/dev/null)
        if [ -n "${fandom_page}" ]; then
            base_ver=$(echo "${fandom_page}" | grep -oE 'https://terraria\.org/api/download/pc-dedicated-server/terraria-server-[0-9]+\.zip' | tail -1 | grep -oE '[0-9]+\.zip' | sed 's/\.zip//')
        fi
    fi

    # 3. Garante piso mínimo seguro (1462 ou a própria versão instalada, o que for maior)
    local floor_ver="1462"
    local inst_ver
    inst_ver=$(get_installed_version)
    if [ -n "${inst_ver}" ] && echo "${inst_ver}" | grep -qE '^[0-9]{3,5}$'; then
        if [ "$(version_to_num "${inst_ver}")" -gt "$(version_to_num "${floor_ver}")" ] 2>/dev/null; then
            floor_ver="${inst_ver}"
        fi
    fi
    if [ -z "${base_ver}" ] || [ "$(version_to_num "${floor_ver}")" -gt "$(version_to_num "${base_ver}")" ] 2>/dev/null; then
        base_ver="${floor_ver}"
    fi

    # 4. Sonda a API oficial da Re-Logic para frente (detecta updates/hotfixes mesmo antes da Wiki atualizar!)
    local prefix="${base_ver:0:3}"
    local patch=0
    if [ ${#base_ver} -ge 4 ]; then
        patch="${base_ver:3:1}"
    fi
    local best="${base_ver}"

    # 4a. Verifica se saiu uma nova versão minor/major (ex: 146x → 147 / 1470 → 148x...)
    while true; do
        local next_prefix=$((10#$prefix + 1))
        if probe_terraria_api "${next_prefix}0"; then
            prefix="${next_prefix}"
            patch=0
            best="${next_prefix}0"
        elif probe_terraria_api "${next_prefix}"; then
            prefix="${next_prefix}"
            patch=0
            best="${next_prefix}"
        elif probe_terraria_api "${next_prefix}1"; then
            prefix="${next_prefix}"
            patch=1
            best="${next_prefix}1"
        else
            break
        fi
    done

    # 4b. Avança todos os hotfixes/patches na branch atual (ex: 1462 → 1463 → 1464...)
    while [ "$patch" -lt 15 ]; do
        local next_patch=$((10#$patch + 1))
        if probe_terraria_api "${prefix}${next_patch}"; then
            patch="${next_patch}"
            best="${prefix}${patch}"
        else
            break
        fi
    done

    # 4c. Verifica micro-hotfixes de 5 dígitos (ex: 1448 → 14481)
    if [ ${#best} -eq 4 ]; then
        local base4="${best:0:4}"
        local micro=1
        while [ "$micro" -le 5 ]; do
            if probe_terraria_api "${base4}${micro}"; then
                best="${base4}${micro}"
                micro=$((micro + 1))
            else
                break
            fi
        done
    fi

    echo "${best}" > "${LATEST_CACHE_FILE}" 2>/dev/null || true
    echo "${best}"
}

# Obtém o link oficial de download da versão mais recente
get_latest_download_link() {
    local latest_ver
    latest_ver=$(get_latest_version)
    if [ -n "${latest_ver}" ]; then
        echo "https://terraria.org/api/download/pc-dedicated-server/terraria-server-${latest_ver}.zip"
    fi
}

# Inicia o launch.sh mantendo stdin e sinais para o processo do Terraria
run_launcher() {
    rm -f "${LATEST_CACHE_FILE}" 2>/dev/null || true
    if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/Terraria/launch.sh" -o /tmp/terraria_launch.sh 2>/dev/null && [ -s /tmp/terraria_launch.sh ]; then
        cp -f /tmp/terraria_launch.sh ./logs/.cached_launch.sh 2>/dev/null || true
        exec bash /tmp/terraria_launch.sh
    elif [ -f "./logs/.cached_launch.sh" ]; then
        exec bash ./logs/.cached_launch.sh
    else
        export TERM=dumb
        export MONO_IOMAP=all
        export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
        exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt
    fi
}

# Garante que ./start.sh seja o bootstrapper dinâmico (para sempre puxar atualizações do script)
ensure_dynamic_start_script() {
    cat <<'EOF' >./start.sh
#!/bin/bash
mkdir -p logs
if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/Terraria/install.sh" -o /tmp/terraria_install.sh 2>/dev/null && [ -s /tmp/terraria_install.sh ]; then
    cp -f /tmp/terraria_install.sh ./logs/.cached_install.sh 2>/dev/null || true
    bash /tmp/terraria_install.sh | tee logs/terminal.log
elif [ -f "./logs/.cached_install.sh" ]; then
    bash ./logs/.cached_install.sh | tee logs/terminal.log
else
    export TERM=dumb
    export MONO_IOMAP=all
    export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
    exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt
fi
EOF
    chmod +x ./start.sh 2>/dev/null || true
}

# Função para realizar a atualização (no diretório atual)
perform_update() {
    local download_link="$1"
    local clean_version="$2"
    local formatted_version=$(format_version "$clean_version")

    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${CYAN}║${RESET}     ${WHITE}🔄  ATUALIZANDO TERRARIA SERVER${RESET}                          ${CYAN}║${RESET}"
    echo -e "${CYAN}║${RESET}     ${CYAN}Nova versão: ${GREEN}${formatted_version}${RESET}                                   ${CYAN}║${RESET}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # Etapa 1: Preservando serverconfig.txt do Pterodactyl e removendo binários antigos
    show_loading "Preparando atualização..." 1
    [ -f "./serverconfig.txt" ] && cp -f ./serverconfig.txt ./serverconfig.txt.pterobak 2>/dev/null
    rm -f ./TerrariaServer 2>/dev/null
    rm -f ./TerrariaServer.bin.x86_64 2>/dev/null
    rm -f ./TerrariaServer.exe 2>/dev/null
    rm -rf ./lib64 2>/dev/null

    # Etapa 2: Baixando nova versão
    echo -e "${CYAN}⬇${RESET}  ${WHITE}Baixando Terraria Server ${GREEN}${formatted_version}${WHITE}...${RESET}"
    curl -sSL "${download_link}" -o terraria-server.zip --progress-bar
    echo -e "${GREEN}✓${RESET}  ${WHITE}Download concluído!${RESET}"

    # Etapa 3: Extraindo arquivos
    show_loading "Extraindo arquivos do servidor..." 2
    unzip -o terraria-server.zip >/dev/null 2>&1

    # Etapa 4: Instalando arquivos (incluindo lib64/libGNS_Wrapper.so para 1.4.6+)
    show_loading "Instalando novos arquivos..." 1
    cp -Rf ${clean_version}/Linux/* ./
    [ -f "./serverconfig.txt.pterobak" ] && mv -f ./serverconfig.txt.pterobak ./serverconfig.txt 2>/dev/null

    # Etapa 5: Configurando permissões
    show_loading "Configurando permissões..." 1
    chmod +x TerrariaServer 2>/dev/null
    chmod +x TerrariaServer.bin.x86_64 2>/dev/null
    chmod +x TerrariaServer.exe 2>/dev/null
    [ -d "./lib64" ] && chmod -R +rx ./lib64 2>/dev/null

    # Etapa 6: Limpando arquivos temporários
    show_loading "Limpando arquivos temporários..." 1
    rm -f terraria-server.zip
    rm -rf "${clean_version}"
    rm -f System* 2>/dev/null
    rm -f monoconfig 2>/dev/null
    rm -f Mono* 2>/dev/null
    rm -f mscorlib.dll 2>/dev/null

    # Atualiza o log de versão
    mkdir -p logs
    echo "Versão Limpa: ${clean_version}" >> logs/run.log

    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${GREEN}║${RESET}     ${WHITE}✅  ATUALIZAÇÃO CONCLUÍDA COM SUCESSO!${RESET}                    ${GREEN}║${RESET}"
    echo -e "${GREEN}║${RESET}     ${WHITE}Versão: ${CYAN}${formatted_version}${RESET}                                         ${GREEN}║${RESET}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
}

# Função para reinstalar/reparar o servidor (baixa arquivos sem apagar saves nem configs)
repair_server() {
    local download_link="$1"
    local clean_version="$2"
    local formatted_version=$(format_version "$clean_version")

    echo ""
    echo -e "${YELLOW}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${YELLOW}║${RESET}     ${WHITE}🔧  REPARANDO/REINSTALANDO TERRARIA SERVER${RESET}                ${YELLOW}║${RESET}"
    echo -e "${YELLOW}║${RESET}     ${CYAN}Versão: ${GREEN}${formatted_version}${RESET}                                         ${YELLOW}║${RESET}"
    echo -e "${YELLOW}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # Etapa 1: Baixando servidor
    echo -e "${CYAN}⬇${RESET}  ${WHITE}Baixando Terraria Server ${GREEN}${formatted_version}${WHITE}...${RESET}"
    curl -sSL "${download_link}" -o terraria-server.zip --progress-bar
    echo -e "${GREEN}✓${RESET}  ${WHITE}Download concluído!${RESET}"

    # Etapa 2: Extraindo arquivos
    show_loading "Extraindo arquivos do servidor..." 2
    unzip -o terraria-server.zip >/dev/null 2>&1

    # Etapa 3: Instalando arquivos (preservando saves e serverconfig.txt existentes)
    show_loading "Instalando arquivos do servidor..." 1
    [ -f "./serverconfig.txt" ] && cp -f ./serverconfig.txt ./serverconfig.txt.pterobak 2>/dev/null

    rm -rf ./lib64 2>/dev/null
    cp -Rf ${clean_version}/Linux/* ./ 2>/dev/null

    [ -f "./serverconfig.txt.pterobak" ] && mv -f ./serverconfig.txt.pterobak ./serverconfig.txt 2>/dev/null

    # Remove DLLs antigas do Mono embutido para usar o Mono do container sem conflito
    rm -f System* 2>/dev/null
    rm -f monoconfig 2>/dev/null
    rm -f Mono* 2>/dev/null
    rm -f mscorlib.dll 2>/dev/null

    # Etapa 4: Configurando permissões
    show_loading "Configurando permissões..." 1
    chmod +x TerrariaServer 2>/dev/null
    chmod +x TerrariaServer.bin.x86_64 2>/dev/null
    chmod +x TerrariaServer.exe 2>/dev/null
    [ -d "./lib64" ] && chmod -R +rx ./lib64 2>/dev/null

    # Etapa 5: Limpando arquivos temporários
    show_loading "Limpando arquivos temporários..." 1
    rm -f terraria-server.zip
    rm -rf "${clean_version}"

    # Cria diretórios necessários se não existirem
    mkdir -p logs
    mkdir -p saves
    mkdir -p saves/Worlds
    [ ! -f "./banlist.txt" ] && touch banlist.txt

    # Atualiza o log de versão
    echo "Versão Limpa: ${clean_version}" >> logs/run.log

    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${GREEN}║${RESET}     ${WHITE}✅  INSTALAÇÃO/REPARO CONCLUÍDO!${RESET}                         ${GREEN}║${RESET}"
    echo -e "${GREEN}║${RESET}     ${WHITE}Versão: ${CYAN}${formatted_version}${RESET}                                         ${GREEN}║${RESET}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""
}

# Verifica se o servidor já está instalado
if [ -f "./TerrariaServer.exe" ]; then
    echo ""
    echo -e "${BLUE}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${BLUE}║${RESET}     ${WHITE}🎮  TERRARIA SERVER DETECTADO${RESET}                             ${BLUE}║${RESET}"
    echo -e "${BLUE}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # Se start.sh antigo for cópia estática, atualiza para o bootstrapper dinâmico
    if [ -f "./start.sh" ] && grep -q "get_latest_version" "./start.sh" 2>/dev/null; then
        ensure_dynamic_start_script
    fi

    show_loading "Verificando versões..." 1

    INSTALLED_VERSION=$(get_installed_version)
    INSTALLED_FORMATTED=$(format_version "${INSTALLED_VERSION}")

    # Normaliza a versão definida pelo usuário no painel (remove pontos: 1.4.6.2 -> 1462)
    USER_VERSION_RAW=$(echo "${TERRARIA_VERSION}" | sed 's/\.//g')
    USER_VERSION_CLEAN="${USER_VERSION_RAW}"
    if [ -n "${USER_VERSION_RAW}" ] && [ "${TERRARIA_VERSION}" != "latest" ]; then
        USER_VERSION_CLEAN=$(resolve_version_code "${USER_VERSION_RAW}")
    fi

    echo ""
    echo -e "  ${WHITE}📦 Versão instalada:    ${CYAN}${INSTALLED_FORMATTED:-Desconhecida}${RESET} ${BLUE}(${INSTALLED_VERSION:-?})${RESET}"

    # ─── CASO 1: AUTO_UPDATE ativado → mantém sempre na versão mais recente oficial ───
    if [ "${AUTO_UPDATE}" = "1" ] || [ "${AUTO_UPDATE}" = "true" ]; then
        LATEST_VERSION=$(get_latest_version)
        LATEST_FORMATTED=$(format_version "${LATEST_VERSION}")

        echo -e "  ${WHITE}🆕 Versão mais recente: ${GREEN}${LATEST_FORMATTED}${RESET} ${BLUE}(${LATEST_VERSION})${RESET}"
        echo ""

        if [ -n "${LATEST_VERSION}" ] && [ "$(version_to_num "${INSTALLED_VERSION}")" != "$(version_to_num "${LATEST_VERSION}")" ]; then
            echo -e "  ${YELLOW}⚠️  Nova versão disponível! Atualizando automaticamente...${RESET}"
            echo ""
            DOWNLOAD_LINK=$(get_latest_download_link)
            perform_update "${DOWNLOAD_LINK}" "${LATEST_VERSION}"
            INSTALLED_VERSION="${LATEST_VERSION}"
        else
            echo -e "  ${GREEN}✅ Servidor já está na versão mais recente!${RESET}"
            echo ""
        fi

        # Auto-reparo caso falte lib64/libGNS_Wrapper.so na 1.4.6+
        if [ -n "${INSTALLED_VERSION}" ] && [ "${INSTALLED_VERSION:0:3}" -ge 146 ] 2>/dev/null && [ ! -f "./lib64/libGNS_Wrapper.so" ]; then
            echo -e "  ${YELLOW}🔧 Biblioteca nativa lib64/libGNS_Wrapper.so ausente. Reparando arquivos...${RESET}"
            repair_server "https://terraria.org/api/download/pc-dedicated-server/terraria-server-${INSTALLED_VERSION}.zip" "${INSTALLED_VERSION}"
        fi

        show_loading "Iniciando servidor Terraria..." 1
        run_launcher

    # ─── CASO 2: Usuário definiu versão específica no painel diferente da instalada ───
    elif [ -n "${TERRARIA_VERSION}" ] \
        && [ "${TERRARIA_VERSION}" != "latest" ] \
        && [ "$(version_to_num "${USER_VERSION_CLEAN}")" != "$(version_to_num "${INSTALLED_VERSION}")" ]; then

        USER_FORMATTED=$(format_version "${USER_VERSION_CLEAN}")
        echo -e "  ${WHITE}🎯 Versão no painel:    ${YELLOW}${USER_FORMATTED}${RESET} ${BLUE}(${USER_VERSION_CLEAN})${RESET}"
        echo ""
        echo -e "  ${YELLOW}⚠️  Versão diferente da instalada! Aplicando versão definida no painel...${RESET}"
        echo ""

        DOWNLOAD_LINK="https://terraria.org/api/download/pc-dedicated-server/terraria-server-${USER_VERSION_CLEAN}.zip"

        if probe_terraria_api "${USER_VERSION_CLEAN}"; then
            perform_update "${DOWNLOAD_LINK}" "${USER_VERSION_CLEAN}"
            INSTALLED_VERSION="${USER_VERSION_CLEAN}"
        else
            echo -e "  ${RED}❌ Link inválido para versão ${USER_FORMATTED}: ${DOWNLOAD_LINK}${RESET}"
            echo -e "  ${YELLOW}⚠️  Iniciando com a versão instalada...${RESET}"
        fi

        show_loading "Iniciando servidor Terraria..." 1
        run_launcher

    # ─── CASO 3: Versão igual à do painel e auto-update desativado → exibe status real e inicia ───
    else
        LATEST_VERSION=$(get_latest_version)
        LATEST_FORMATTED=$(format_version "${LATEST_VERSION}")
        echo -e "  ${WHITE}🆕 Versão mais recente: ${GREEN}${LATEST_FORMATTED}${RESET} ${BLUE}(${LATEST_VERSION})${RESET}"
        echo ""

        if [ -n "${LATEST_VERSION}" ] && [ "$(version_to_num "${LATEST_VERSION}")" -gt "$(version_to_num "${INSTALLED_VERSION}")" ] 2>/dev/null; then
            echo -e "  ${YELLOW}💡 Há uma atualização disponível (${LATEST_FORMATTED})! Ative 'Atualização Automática' na aba Startup para atualizar.${RESET}"
        else
            echo -e "  ${GREEN}✅ Servidor está na versão mais recente!${RESET}"
        fi

        # Auto-reparo caso falte lib64/libGNS_Wrapper.so na 1.4.6+
        if [ -n "${INSTALLED_VERSION}" ] && [ "${INSTALLED_VERSION:0:3}" -ge 146 ] 2>/dev/null && [ ! -f "./lib64/libGNS_Wrapper.so" ]; then
            echo ""
            echo -e "  ${YELLOW}🔧 Biblioteca nativa lib64/libGNS_Wrapper.so ausente. Reparando arquivos...${RESET}"
            repair_server "https://terraria.org/api/download/pc-dedicated-server/terraria-server-${INSTALLED_VERSION}.zip" "${INSTALLED_VERSION}"
        fi

        echo -e "  ${CYAN}ℹ️  Iniciando servidor...${RESET}"
        echo ""
        run_launcher
    fi
fi

# Verifica se os arquivos essenciais do servidor existem
check_server_files() {
    if [ -f "./TerrariaServer.exe" ] && [ -f "./TerrariaServer.bin.x86_64" ]; then
        return 0  # Arquivos existem
    else
        return 1  # Arquivos faltando
    fi
}

# Instalação/Reinstalação do servidor (quando arquivos estão faltando)
if ! check_server_files; then
    echo ""
    echo -e "${YELLOW}╔═══════════════════════════════════════════════════════════════╗${RESET}"
    echo -e "${YELLOW}║${RESET}     ${WHITE}⚠️  INSTALANDO ARQUIVOS DO SERVIDOR${RESET}                       ${YELLOW}║${RESET}"
    echo -e "${YELLOW}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # Detecta se estamos em contexto de instalação ou start
    if [ -d "/mnt/server" ] && [ -w "/mnt/server" ]; then
        # Contexto de INSTALAÇÃO (Pterodactyl install script)
        echo -e "${BLUE}Contexto: Instalação${RESET}"
        apk add --no-cache --upgrade curl wget file unzip zip 2>/dev/null || true
        mkdir -p /mnt/server/
        cd /mnt/server/ || exit
        mkdir -p logs

        DOWNLOAD_LINK=""
        CLEAN_VERSION=""

        printf "Buscando link de download...\n"

        if [ "${TERRARIA_VERSION}" = "latest" ] || [ -z "${TERRARIA_VERSION}" ]; then
            CLEAN_VERSION=$(get_latest_version)
            if [ -n "${CLEAN_VERSION}" ]; then
                DOWNLOAD_LINK="https://terraria.org/api/download/pc-dedicated-server/terraria-server-${CLEAN_VERSION}.zip"
            fi
        else
            RAW_CLEAN=$(echo "${TERRARIA_VERSION}" | sed 's/\.//g')
            CLEAN_VERSION=$(resolve_version_code "${RAW_CLEAN}")
            DOWNLOAD_LINK="https://terraria.org/api/download/pc-dedicated-server/terraria-server-${CLEAN_VERSION}.zip"
            printf "Versão específica solicitada: ${DOWNLOAD_LINK}\n"
        fi

        # Validação final do link
        if [ -z "${DOWNLOAD_LINK}" ] || ! probe_terraria_api "${CLEAN_VERSION}"; then
            printf "ERRO: Não foi possível encontrar um link de download válido para '${TERRARIA_VERSION}'!\n"
            printf "Verifique a versão especificada ou use 'latest'.\n"
            rm -f "${LATEST_CACHE_FILE}" 2>/dev/null || true
            exit 2
        fi

        printf "Link válido encontrado: ${DOWNLOAD_LINK}\n"
        if [ "${TERRARIA_VERSION}" = "1.4.4" ] || [ "${TERRARIA_VERSION}" = "144" ]; then
            CLEAN_VERSION="144"
            cat <<EOF >logs/run.log
Atenção, essa versão há um erro GRAVE!!!
Versão: ${TERRARIA_VERSION}
Link: https://terraria.org/api/download/pc-dedicated-server/terraria-server-144.zip
Arquivo: terraria-server-144.zip
Versão Limpa: 144
EOF
            curl -sSL "https://terraria.org/api/download/pc-dedicated-server/terraria-server-144.zip" -o terraria-server-144.zip
            printf "Extraindo arquivos do servidor...\n"
            unzip -o terraria-server-144.zip >/dev/null 2>&1
            cp -Rf 144/Linux/* ./
        else
            cat <<EOF >logs/run.log
Versão: ${CLEAN_VERSION}
Link: ${DOWNLOAD_LINK}
Arquivo: ${DOWNLOAD_LINK##*/}
Versão Limpa: ${CLEAN_VERSION}
EOF
            printf "Baixando '${DOWNLOAD_LINK}'...\n"
            curl -sSL "${DOWNLOAD_LINK}" -o "${DOWNLOAD_LINK##*/}"
            printf "Extraindo arquivos do servidor...\n"
            unzip -o "${DOWNLOAD_LINK##*/}" >/dev/null 2>&1
            cp -Rf ${CLEAN_VERSION}/Linux/* ./
        fi

        mkdir -p saves
        mkdir -p saves/Worlds
        chmod +x TerrariaServer 2>/dev/null
        chmod +x TerrariaServer.bin.x86_64 2>/dev/null
        chmod +x TerrariaServer.exe 2>/dev/null
        [ -d "./lib64" ] && chmod -R +rx ./lib64 2>/dev/null
        touch banlist.txt

        printf "Limpando arquivos temporários...\n"
        rm -f System* 2>/dev/null
        rm -f monoconfig 2>/dev/null
        rm -f Mono* 2>/dev/null
        rm -f mscorlib.dll 2>/dev/null
        rm -f serverconfig.txt 2>/dev/null
        rm -f "${DOWNLOAD_LINK##*/}" 2>/dev/null
        rm -rf "${CLEAN_VERSION}" 2>/dev/null
        rm -f "${LATEST_CACHE_FILE}" 2>/dev/null || true

        printf "Gerando serverconfig.txt e start.sh...\n"
        cat <<EOF >serverconfig.txt
||----------------------------------------------------------------||
Note: To change any value go to Startup, and change there!
Notas: Para alterar qualquer valor va para Startup, e altere la!
||----------------------------------------------------------------||
world=
worldpath=
modpath=
banlist=
port=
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

        ensure_dynamic_start_script
        printf "Install complete.\n"

    else
        # Contexto de START (servidor rodando sem binários na pasta)
        echo -e "${BLUE}Contexto: Reparo (arquivos do servidor faltando)${RESET}"

        show_loading "Buscando versão para reparo..." 1

        if [ -n "${TERRARIA_VERSION}" ] && [ "${TERRARIA_VERSION}" != "latest" ]; then
            RAW_CLEAN=$(echo "${TERRARIA_VERSION}" | sed 's/\.//g')
            TARGET_VERSION=$(resolve_version_code "${RAW_CLEAN}")
            if ! probe_terraria_api "${TARGET_VERSION}"; then
                TARGET_VERSION=$(get_latest_version)
            fi
        else
            TARGET_VERSION=$(get_latest_version)
        fi
        DOWNLOAD_LINK="https://terraria.org/api/download/pc-dedicated-server/terraria-server-${TARGET_VERSION}.zip"

        if [ -n "${TARGET_VERSION}" ] && probe_terraria_api "${TARGET_VERSION}"; then
            echo -e "${WHITE}Versão selecionada: ${GREEN}$(format_version "${TARGET_VERSION}")${RESET}"
            repair_server "${DOWNLOAD_LINK}" "${TARGET_VERSION}"

            # Após reparar, inicia o servidor
            show_loading "Iniciando servidor Terraria..." 1
            run_launcher
        else
            echo -e "${RED}ERRO: Não foi possível encontrar link de download!${RESET}"
            rm -f "${LATEST_CACHE_FILE}" 2>/dev/null || true
            exit 1
        fi
    fi
fi
