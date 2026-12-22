# =============================================================================
# Configuração modular para Fish Shell (~/.config/fish/conf.d/99-custom.fish)
# Não sobrescreve a configuração nativa do CachyOS — apenas complementa!
# =============================================================================

# Garante ~/.local/bin no PATH (onde o Antigravity CLI `agy` é instalado)
fish_add_path -m ~/.local/bin

# Inicializa zoxide (navegação inteligente de pastas com `z`)
if type -q zoxide
    zoxide init fish | source
end

# Inicializa atalhos do fzf (Ctrl+R histórico, Ctrl+T arquivos, Alt+C pastas)
if type -q fzf
    fzf --fish | source
end

# Aliases modernos (só ativa se a ferramenta estiver instalada)
if type -q eza
    alias ls="eza --icons --group-directories-first"
    alias ll="eza -la --icons --group-directories-first"
    alias lt="eza --tree --level=2 --icons"
end

if type -q bat
    alias cat="bat --paging=never"
end

if type -q lazygit
    alias lg="lazygit"
end

# Atalhos úteis para manutenção no CachyOS
alias update="paru -Syu"
alias cleanup="sudo pacman -Rns (pacman -Qtdq)"
