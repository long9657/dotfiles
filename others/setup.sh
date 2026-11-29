#!/usr/bin/env bash
set -e

PKGS=(
    'stow' 'bat' 'tmux' 'lsd' 'zoxide' 'fzf' 'ripgrep' 'fd' 'tree'
    'qutebrowser' 'bob' 'python-pip' 'nodejs' 'npm'
    'ttf-inconsolata-nerd' 'xarchiver'
    'ttf-jetbrains-mono-nerd' 'zsh' 'tree-sitter-cli' 'kitty' 
    'kanshi' 'ghostty' 'flatpak' 'lazygit' 'fastfetch' 'fcitx5-config-qt' 'zip'
)

install_bluetooth() {
    echo "📶 Installing Bluetooth stack..."
    sudo pacman -S --noconfirm --needed bluez bluez-utils blueman
    sudo systemctl enable --now bluetooth
}

sudo pacman -Syu --noconfirm --needed "${PKGS[@]}"
install_bluetooth

[ ! -d "$HOME/.oh-my-zsh" ] && sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

ZC=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
[ ! -d "$ZC/plugins/zsh-autosuggestions" ] && git clone https://github.com/zsh-users/zsh-autosuggestions "$ZC/plugins/zsh-autosuggestions"
[ ! -d "$ZC/plugins/zsh-syntax-highlighting" ] && git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZC/plugins/zsh-syntax-highlighting"
[ ! -d "$HOME/.tmux/plugins/tpm" ] && git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

if [ "$SHELL" != "$(which zsh)" ]; then
    sudo chsh -s "$(which zsh)" "$USER"
fi

[ ! -d "$HOME/.sdkman" ] && curl -s "https://get.sdkman.io?ci=true" | bash

source "$HOME/.sdkman/bin/sdkman-init.sh"

# `sdk list` shows every available version, so check the install folder instead
for v in 17.0.12-oracle 26.0.2-oracle; do
    [ -d "$SDKMAN_DIR/candidates/java/$v" ] || sdk install java "$v"
done

flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub com.discordapp.Discord
flatpak install -y flathub com.getpostman.Postman
flatpak install -y flathub com.github.tchx84.Flatseal

flatpak override --user --socket=wayland
flatpak override --user --env=ELECTRON_OZONE_PLATFORM_HINT=auto

pkill -x ibus-daemon || true

if ! command -v yay >/dev/null; then
    sudo pacman -S --noconfirm --needed git base-devel
    tmp="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$tmp"
fi

yay -S --noconfirm --needed --ask 4 fcitx5-lotus-bin

sudo systemctl enable --now fcitx5-lotus-server@$(whoami).service || (sudo systemd-sysusers && sudo systemctl enable --now fcitx5-lotus-server@$(whoami).service)

# Desktop configs (Noctalia, kanshi) via stow. The sway desktop itself comes from the sway repo (noctalia branch).
if [ -d "$HOME/dotfiles/noctalia" ]; then
    stow -d "$HOME/dotfiles" -t "$HOME" noctalia kanshi \
        || echo "stow conflict: move the existing ~/.config/noctalia or ~/.config/kanshi aside and rerun"
    command -v noctalia >/dev/null && noctalia msg config-reload 2>/dev/null || true
fi
