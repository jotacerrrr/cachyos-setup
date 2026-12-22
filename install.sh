#!/usr/bin/env bash
# =============================================================================
# CachyOS Post-Install Setup (KDE Plasma + AMD/NVIDIA + Dual-Boot Friendly)
# Uso:
#   ./install.sh                              # Modo interativo (escolhe cada módulo)
#   ./install.sh --all                        # Instala todos os módulos principais
#   ./install.sh --only base,apps,terminal    # Instala apenas os módulos escolhidos
#   ./install.sh --dry-run                    # Apenas mostra os comandos sem executar
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$SCRIPT_DIR/packages"
FISH_CONF_SRC="$SCRIPT_DIR/configs/fish/99-custom.fish"

# Cores para saída no terminal
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

DRY_RUN=0
INSTALL_ALL=0
ONLY_MODULES=""
AUR_HELPER=""

# -----------------------------------------------------------------------------
# Utilitários de log e execução
# -----------------------------------------------------------------------------
log_header() {
    printf "\n${BOLD}${CYAN}==> %s${NC}\n" "$1"
}

log_info() {
    printf "${BLUE}[INFO]${NC} %s\n" "$1"
}

log_ok() {
    printf "${GREEN}[OK]${NC} %s\n" "$1"
}

log_warn() {
    printf "${YELLOW}[AVISO]${NC} %s\n" "$1"
}

log_err() {
    printf "${RED}[ERRO]${NC} %s\n" "$1" >&2
}

run_cmd() {
    if (( DRY_RUN )); then
        printf "${YELLOW}[DRY-RUN]${NC} %s\n" "$*"
    else
        "$@"
    fi
}

ask_yes_no() {
    local prompt="$1"
    local default="${2:-S}"
    local answer=""

    if [[ "$default" =~ ^[SsYy]$ ]]; then
        read -r -p "$prompt [S/n]: " answer || answer=""
        answer="${answer:-S}"
    else
        read -r -p "$prompt [s/N]: " answer || answer=""
        answer="${answer:-N}"
    fi

    [[ "$answer" =~ ^[SsYy]$ ]]
}

usage() {
    cat <<'EOF'
Uso: ./install.sh [opções]

Opções:
  --all                 Instala todos os módulos principais sem perguntas
  --only LISTA          Instala apenas os módulos separados por vírgula
                        Módulos disponíveis:
                          base, apps, terminal, dev, antigravity, gaming, rgb, extras
  --dry-run             Simula a execução mostrando os comandos sem alterar o sistema
  -h, --help            Mostra esta ajuda

Exemplos:
  ./install.sh
  ./install.sh --all
  ./install.sh --only base,terminal,dev,antigravity
  ./install.sh --all --dry-run
EOF
}

# -----------------------------------------------------------------------------
# Leitura e instalação de pacotes
# -----------------------------------------------------------------------------
read_packages() {
    local file="$1"
    [[ -f "$file" ]] || return 0
    sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$file" | grep -v '^$' || true
}

install_pacman_packages() {
    local -a pkgs=("$@")
    if (( ${#pkgs[@]} == 0 )); then
        return 0
    fi
    log_info "pacman (${#pkgs[@]}): ${pkgs[*]}"
    run_cmd sudo pacman -S --needed --noconfirm "${pkgs[@]}"
}

install_pacman_file() {
    local file="$1"
    local -a pkgs=()
    mapfile -t pkgs < <(read_packages "$file")
    if (( ${#pkgs[@]} > 0 )); then
        install_pacman_packages "${pkgs[@]}"
    fi
}

install_aur_packages() {
    local -a pkgs=("$@")
    if (( ${#pkgs[@]} == 0 )); then
        return 0
    fi
    if [[ -z "$AUR_HELPER" ]]; then
        log_warn "Nenhum AUR helper (paru/yay) encontrado. Pulando: ${pkgs[*]}"
        return 0
    fi
    log_info "$AUR_HELPER (${#pkgs[@]}): ${pkgs[*]}"
    run_cmd "$AUR_HELPER" -S --needed --noconfirm "${pkgs[@]}"
}

install_aur_file() {
    local file="$1"
    local -a pkgs=()
    mapfile -t pkgs < <(read_packages "$file")
    if (( ${#pkgs[@]} > 0 )); then
        install_aur_packages "${pkgs[@]}"
    fi
}

# -----------------------------------------------------------------------------
# Verificações iniciais
# -----------------------------------------------------------------------------
preflight_checks() {
    if (( EUID == 0 )); then
        log_err "Não rode este script como root (sudo ./install.sh)."
        log_err "Execute como seu usuário normal: ./install.sh"
        exit 1
    fi

    if ! command -v pacman >/dev/null 2>&1; then
        log_err "pacman não encontrado. Este script foi feito para CachyOS / Arch Linux."
        exit 1
    fi

    if command -v paru >/dev/null 2>&1; then
        AUR_HELPER="paru"
    elif command -v yay >/dev/null 2>&1; then
        AUR_HELPER="yay"
    else
        log_warn "paru/yay não encontrados. Pacotes AUR serão pulados."
    fi

    log_header "Atualizando repositórios e sistema"
    run_cmd sudo pacman -Syu --noconfirm
}

# -----------------------------------------------------------------------------
# Módulos de instalação
# -----------------------------------------------------------------------------
module_base() {
    log_header "Módulo: Base do sistema, compactadores, fontes e Flatpak"
    install_pacman_file "$PKG_DIR/base.txt"

    if command -v flatpak >/dev/null 2>&1 || (( DRY_RUN )); then
        log_info "Configurando repositório Flathub para Flatpak"
        run_cmd flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    fi
    log_ok "Base instalada."
}

module_apps() {
    log_header "Módulo: Apps do dia a dia (Firefox, Discord, Spotify, Obsidian, VLC)"
    install_pacman_file "$PKG_DIR/apps.txt"
    log_ok "Apps do dia a dia instalados."
}

module_terminal() {
    log_header "Módulo: Fish Shell + ferramentas modernas de terminal"
    install_pacman_file "$PKG_DIR/terminal.txt"

    if [[ -f "$FISH_CONF_SRC" ]]; then
        local fish_conf_dir="$HOME/.config/fish/conf.d"
        local fish_conf_dst="$fish_conf_dir/99-custom.fish"
        log_info "Instalando config modular do Fish em $fish_conf_dst"
        run_cmd mkdir -p "$fish_conf_dir"
        run_cmd cp "$FISH_CONF_SRC" "$fish_conf_dst"
    fi

    if command -v fish >/dev/null 2>&1; then
        local fish_path
        fish_path="$(command -v fish)"
        if [[ "${SHELL:-}" != "$fish_path" ]]; then
            log_info "Definindo Fish ($fish_path) como shell padrão"
            run_cmd chsh -s "$fish_path" || log_warn "Não foi possível alterar o shell padrão automaticamente."
        fi
    fi

    log_ok "Terminal e Fish configurados."
}

module_dev() {
    log_header "Módulo: Desenvolvimento base (Git, GitHub CLI, Node, Python, Java, .NET)"
    install_pacman_file "$PKG_DIR/dev.txt"

    if (( ! INSTALL_ALL )) && (( ! DRY_RUN )); then
        local current_name current_email
        current_name="$(git config --global user.name 2>/dev/null || true)"
        current_email="$(git config --global user.email 2>/dev/null || true)"

        if [[ -z "$current_name" || -z "$current_email" ]]; then
            if ask_yes_no "Deseja configurar seu nome e e-mail globais no Git agora?" "S"; then
                read -r -p "Git user.name: " git_name
                read -r -p "Git user.email: " git_email
                if [[ -n "$git_name" ]]; then
                    git config --global user.name "$git_name"
                fi
                if [[ -n "$git_email" ]]; then
                    git config --global user.email "$git_email"
                fi
                git config --global init.defaultBranch main
                log_ok "Git configurado."
            fi
        fi
    fi

    log_ok "Ambiente de desenvolvimento base instalado."
}

module_antigravity() {
    log_header "Módulo: Google Antigravity CLI (agy)"
    if command -v agy >/dev/null 2>&1; then
        log_ok "Antigravity CLI (agy) já está instalado: $(agy --version 2>/dev/null || true)"
        return 0
    fi

    log_info "Instalando Antigravity CLI via instalador oficial (https://antigravity.google/cli/install.sh)"
    if (( DRY_RUN )); then
        printf "${YELLOW}[DRY-RUN]${NC} curl -fsSL https://antigravity.google/cli/install.sh | bash\n"
    else
        curl -fsSL https://antigravity.google/cli/install.sh | bash
    fi
    log_ok "Antigravity CLI instalado! Após abrir um novo terminal Fish, rode 'agy' para autenticar."
}

module_gaming() {
    log_header "Módulo: Jogos completos (CachyOS Gaming + GPU Screen Recorder + ProtonUp-Qt)"
    install_pacman_file "$PKG_DIR/gaming.txt"
    install_aur_file "$PKG_DIR/gaming-aur.txt"
    log_ok "Pacotes de jogos instalados."
}

module_rgb() {
    log_header "Módulo: OpenRGB (controle de RGB para ASUS Aura / RAM / periféricos)"
    install_pacman_file "$PKG_DIR/rgb.txt"

    log_info "Habilitando módulo de kernel i2c-dev (necessário para detectar RAM e placa-mãe)"
    if (( DRY_RUN )); then
        printf "${YELLOW}[DRY-RUN]${NC} echo 'i2c-dev' | sudo tee /etc/modules-load.d/i2c-dev.conf\n"
        printf "${YELLOW}[DRY-RUN]${NC} sudo modprobe i2c-dev\n"
        printf "${YELLOW}[DRY-RUN]${NC} sudo usermod -aG i2c %s\n" "$USER"
    else
        echo "i2c-dev" | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
        sudo modprobe i2c-dev || log_warn "Não foi possível carregar i2c-dev agora; será carregado no próximo boot."
        if getent group i2c >/dev/null 2>&1; then
            sudo usermod -aG i2c "$USER"
        fi
    fi

    log_ok "OpenRGB configurado (reinicie o PC para aplicar permissões de i2c)."
}

module_extras() {
    log_header "Módulo: Extras opcionais"

    if (( INSTALL_ALL )); then
        log_info "Modo --all: pulando extras interativos. Use './install.sh --only extras' para escolher extras."
        return 0
    fi

    if ask_yes_no "Instalar Google Chrome (AUR) além do Firefox?" "N"; then
        install_aur_packages google-chrome
    fi

    if ask_yes_no "Instalar Vesktop (Discord com Vencord + áudio no compartilhamento de tela no Wayland)?" "N"; then
        install_aur_packages vesktop-bin
    fi

    if ask_yes_no "Instalar Wallpaper Engine KDE Plugin (para usar wallpapers animados da Steam no KDE Plasma)?" "S"; then
        install_aur_packages wallpaper-engine-kde-plugin-git
    fi

    if ask_yes_no "Instalar CurseForge (AUR) para mods de jogos?" "N"; then
        install_aur_packages curseforge-appimage
    fi

    if ask_yes_no "Instalar Prism Launcher (melhor launcher para Minecraft + modpacks CurseForge/Modrinth)?" "N"; then
        install_pacman_packages prismlauncher
    fi

    if ask_yes_no "Instalar OBS Studio (gravação/live avançada)?" "N"; then
        install_pacman_packages obs-studio
    fi

    if ask_yes_no "Instalar Docker (containers nativos no Linux)?" "N"; then
        install_pacman_packages docker docker-compose
        run_cmd sudo systemctl enable --now docker
        run_cmd sudo usermod -aG docker "$USER"
        log_warn "Reinicie a sessão para usar 'docker' sem sudo."
    fi

    if ask_yes_no "Instalar DBeaver (gerenciador gráfico de MySQL/PostgreSQL/SQLite)?" "N"; then
        install_pacman_packages dbeaver
    fi

    log_ok "Extras finalizados."
}

# -----------------------------------------------------------------------------
# Parse de argumentos e orquestração
# -----------------------------------------------------------------------------
parse_args() {
    while (( $# > 0 )); do
        case "$1" in
            --all)
                INSTALL_ALL=1
                ;;
            --only)
                shift
                if (( $# == 0 )); then
                    log_err "--only requer uma lista de módulos (ex.: --only base,dev,gaming)"
                    exit 1
                fi
                ONLY_MODULES="$1"
                ;;
            --dry-run)
                DRY_RUN=1
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                log_err "Opção desconhecida: $1"
                usage
                exit 1
                ;;
        esac
        shift
    done
}

run_module_by_name() {
    case "$1" in
        base)        module_base ;;
        apps)        module_apps ;;
        terminal)    module_terminal ;;
        dev)         module_dev ;;
        antigravity) module_antigravity ;;
        gaming)      module_gaming ;;
        rgb)         module_rgb ;;
        extras)      module_extras ;;
        *)
            log_err "Módulo desconhecido: '$1'"
            log_info "Módulos válidos: base, apps, terminal, dev, antigravity, gaming, rgb, extras"
            exit 1
            ;;
    esac
}

main() {
    parse_args "$@"

    printf "${BOLD}${CYAN}"
    cat <<'BANNER'
============================================================
         CachyOS Post-Install Setup (KDE Plasma)
============================================================
BANNER
    printf "${NC}"

    if (( DRY_RUN )); then
        log_warn "Modo DRY-RUN ativo: nenhum comando será executado de verdade."
    fi

    preflight_checks

    if [[ -n "$ONLY_MODULES" ]]; then
        IFS=',' read -r -a selected <<< "$ONLY_MODULES"
        for mod in "${selected[@]}"; do
            run_module_by_name "$mod"
        done
    elif (( INSTALL_ALL )); then
        module_base
        module_apps
        module_terminal
        module_dev
        module_antigravity
        module_gaming
        module_rgb
    else
        if ask_yes_no "Instalar Base do sistema (7zip/unrar, fontes, Flatpak, Mission Center)?" "S"; then module_base; fi
        if ask_yes_no "Instalar Apps do dia a dia (Firefox, Discord, Spotify, Obsidian, VLC)?" "S"; then module_apps; fi
        if ask_yes_no "Configurar Fish Shell + ferramentas modernas de terminal (eza, bat, fzf, zoxide, btop, lazygit)?" "S"; then module_terminal; fi
        if ask_yes_no "Instalar Dev base (Git, GitHub CLI, Node.js, Python/uv, Java, .NET)?" "S"; then module_dev; fi
        if ask_yes_no "Instalar Google Antigravity CLI (agy)?" "S"; then module_antigravity; fi
        if ask_yes_no "Instalar Jogos completos (CachyOS Gaming Meta + Steam/Heroic/Lutris + GPU Screen Recorder + ProtonUp-Qt)?" "S"; then module_gaming; fi
        if ask_yes_no "Instalar e configurar OpenRGB (controle de RGB para ASUS/RAM)?" "S"; then module_rgb; fi
        if ask_yes_no "Escolher extras opcionais (Chrome, Vesktop, Wallpaper Engine KDE, CurseForge, OBS, Docker, DBeaver)?" "S"; then module_extras; fi
    fi

    log_header "Setup finalizado!"
    cat <<'EOF'
Próximos passos recomendados:
  1. Reinicie o computador (especialmente se instalou OpenRGB, Gaming ou Docker).
  2. Abra o terminal Fish e rode `agy` para fazer login no Google Antigravity CLI.
  3. Rode `gh auth login` para autenticar no GitHub CLI.
  4. Para clips estilo ShadowPlay, abra o "GPU Screen Recorder" e ative o Replay Instantâneo.
  5. Para RGB, abra o "OpenRGB", salve seu perfil e ative para carregar no login.
EOF
}

main "$@"
