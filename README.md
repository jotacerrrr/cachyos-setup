# CachyOS Post-Install Setup

Repositório modular para deixar uma instalação limpa do **CachyOS (KDE Plasma)** pronta rapidamente com todos os programas, ferramentas de terminal, jogos e utilitários essenciais — pensado para rodar em **dual-boot com Windows** (hardware AMD + ASUS + NVIDIA).

---

## Como usar após instalar o CachyOS

1. Clone o repositório e execute o instalador:

```bash
git clone https://github.com/jotacerrrr/cachyos-setup.git
cd cachyos-setup
chmod +x install.sh
./install.sh
```

> **Dica:** você também pode rodar de forma automatizada ou testar antes sem alterar nada:
> ```bash
> # Testar o que seria executado (sem instalar nada)
> ./install.sh --all --dry-run
>
> # Instalar todos os módulos principais sem perguntas
> ./install.sh --all
>
> # Instalar apenas módulos específicos
> ./install.sh --only base,terminal,dev,antigravity
> ```

---

## Estrutura do repositório

```text
cachyos-setup/
├── install.sh                    # Instalador interativo e modular
├── packages/
│   ├── base.txt                  # Compactadores (7zip/unrar), fontes, Flatpak, Mission Center
│   ├── apps.txt                  # Firefox, Discord, Spotify, Obsidian, VLC
│   ├── terminal.txt              # Fish + btop, eza, bat, fzf, ripgrep, zoxide, lazygit, tmux
│   ├── dev.txt                   # Git, GitHub CLI, Node.js, Python/uv, Java, .NET
│   ├── gaming.txt                # cachyos-gaming-meta, cachyos-gaming-applications, gpu-screen-recorder-ui
│   ├── gaming-aur.txt            # protonup-qt (AUR)
│   └── rgb.txt                   # OpenRGB + i2c-tools
└── configs/
    └── fish/
        └── 99-custom.fish        # Aliases e integrações (zoxide, fzf, ~/.local/bin pro agy)
```

Para adicionar ou remover qualquer pacote no futuro, basta editar o arquivo `.txt` correspondente dentro de `packages/` — linhas começando com `#` são ignoradas.

---

## O que cada módulo instala

| Módulo | O que inclui |
| :--- | :--- |
| **`base`** | `7zip`, `unrar`, `unzip`, `flatpak` (+ Flathub), `mission-center`, fontes Noto/Emoji/JetBrains Mono Nerd |
| **`apps`** | `firefox`, `discord`, `spotify-launcher`, `obsidian`, `vlc` |
| **`terminal`** | `fish` + `btop`, `fastfetch`, `eza`, `bat`, `ripgrep`, `fd`, `fzf`, `zoxide`, `lazygit`, `tmux`, `jq` + config modular em `~/.config/fish/conf.d/99-custom.fish` |
| **`dev`** | `git`, `github-cli`, `nodejs`, `npm`, `python`, `python-pip`, `uv`, `jdk-openjdk`, `dotnet-sdk`, `dotnet-runtime` |
| **`antigravity`** | Google Antigravity CLI (`agy`) via instalador oficial (`~/.local/bin/agy`) |
| **`gaming`** | `cachyos-gaming-meta`, `cachyos-gaming-applications` (Steam, Heroic, Lutris, MangoHud, GOverlay, Gamescope, Proton-CachyOS), `gpu-screen-recorder-ui` e `protonup-qt` |
| **`rgb`** | `openrgb` + `i2c-tools` + habilitação automática do módulo `i2c-dev` |
| **`extras`** *(interativo)* | Google Chrome, Vesktop, Wallpaper Engine KDE Plugin, CurseForge, Prism Launcher, OBS Studio, Docker e DBeaver |

---

## Checklist rápido para Dual-Boot (Windows + CachyOS)

Antes e durante a instalação do CachyOS:

1. **No Windows (antes de instalar):**
   - Desative a **Inicialização Rápida (Fast Startup)** no Painel de Controle → Opções de Energia (evita partições travadas e bugs de rede/Wi-Fi/Bluetooth).
   - Se usar **BitLocker**, salve sua chave de recuperação ou desative antes de redimensionar partições.
   - Reserve espaço livre não alocado (ou um SSD dedicado pro CachyOS — ideal!).
2. **Na BIOS (ASUS):**
   - Deixe em modo **UEFI** (CSM desativado).
   - Se for manter dual-boot com Windows para **Valorant / LoL**, lembre que o Riot Vanguard exige **Secure Boot** ativado no Windows: instale o CachyOS com Secure Boot desligado e depois habilite novamente seguindo o guia de Secure Boot (`sbctl`) da Wiki do CachyOS caso queira voltar a jogar Valorant/LoL.
3. **No instalador do CachyOS:**
   - **Sistema de arquivos:** escolha **Btrfs** (o CachyOS configura **snapshots automáticos**; se uma atualização quebrar algo, você volta no tempo direto no menu de boot!).
   - **Bootloader:** **Limine** ou **GRUB** (ambos integram com snapshots Btrfs e detectam o Windows).
   - **Interface:** **KDE Plasma**.
   - **Drivers NVIDIA:** o CachyOS detecta sua placa NVIDIA e instala o driver automaticamente.

---

## Dicas rápidas pós-instalação

### GPU Screen Recorder (equivalente ao NVIDIA ShadowPlay)
- Abra o **GPU Screen Recorder** no menu iniciar.
- Ative o **Replay Instantâneo** (ex.: últimos 60 ou 120 segundos), escolha o atalho para salvar clipes e deixe iniciar com o sistema. Ele usa o encoder **NVENC** da sua NVIDIA com quase zero impacto no FPS.

### OpenRGB (substituto do Armoury Crate)
- Após instalar o módulo `rgb` e **reiniciar o PC**, abra o **OpenRGB**.
- Ajuste as cores da placa-mãe ASUS / RAM / periféricos e salve um perfil (ex.: `padrao.orp`).
- Nas configurações do OpenRGB (ou em *Configurações do Sistema → Inicialização Automática* do KDE), adicione `openrgb --startminimized --profile padrao` para aplicar automaticamente ao ligar o PC.

### Wallpaper Engine no KDE Plasma
- Baixar o **Wallpaper Engine** na Steam baixa os arquivos dos wallpapers, mas no Linux ele não troca o papel de parede do KDE sozinho.
- Instale o extra **`wallpaper-engine-kde-plugin-git`** (oferecido no módulo `extras` do `install.sh`).
- Depois: clique com o botão direito na Área de Trabalho → **Configurar Área de Trabalho e Papel de Parede** → **Tipo de papel de parede: Wallpaper Engine for KDE** → aponte para a pasta da Steam do Wallpaper Engine.

### Sincronizar relógio entre Windows e Linux (Dual-Boot)
Se o horário do Windows ficar 3 horas adiantado/atrasado ao alternar entre sistemas, rode uma vez no **CachyOS**:

```bash
timedatectl set-local-rtc 1 --adjust-system-clock
```

### Manutenção no dia a dia (atalhos do Fish)
Com `99-custom.fish` instalado, você ganha alguns atalhos prontos no terminal:
- `update` → atualiza sistema + AUR (`paru -Syu`)
- `cleanup` → remove pacotes órfãos sem uso
- `ll` / `lt` → listagem moderna de arquivos com ícones (`eza`)
- `z <pasta>` → pula direto para pastas frequentes (`zoxide`)
- `lg` → interface visual para Git no terminal (`lazygit`)
- `agy` → inicia o Google Antigravity CLI
