#!/bin/bash
set -euo pipefail

# 1. Install Homebrew if not already installed
if ! command -v brew &> /dev/null; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
    echo "Homebrew is already installed."
fi

# Ensure brew is on PATH (fresh installs on Apple Silicon use /opt/homebrew)
if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
fi

# 2. Install Homebrew packages
echo "Installing Homebrew packages (zsh, bat, zoxide, fzf, postgresql@18, gh, jq, rg, exa, fd, nano, cloc, git, trash-cli, wget, railway, fnm)..."
brew install zsh bat zoxide fzf postgresql@18 gh jq rg exa fd nano cloc git trash-cli wget railway fnm watchman

# 3. Install Homebrew casks
echo "Installing Visual Studio Code (cask)..."
brew install --cask visual-studio-code
echo "Installing Cursor (cask)..."
brew install --cask cursor
echo "Installing iTerm2 (cask)..."
brew install --cask iterm2
echo "Installing Transmission (cask)..."
brew install --cask transmission
echo "Installing IINA (cask)..."
brew install --cask iina
echo "Installing Handy (cask)..."
brew install --cask handy

echo "Installing TablePlus (cask)..."
brew install --cask tableplus

echo "Installing Docker (cask)..."
brew install --cask docker

echo "Installing Tailscale (cask)..."
brew install --cask tailscale

echo "Installing Dictionaries"
brew install --cask dictionaries

echo "installing developer apps with brew cask"
brew install --cask qlcolorcode qlstephen quicklook-json \
  firefox google-chrome popcorn-time qlimagesize visual-studio-code \ 
qlmarkdown webpquicklook tidal iterm2

# 4. Install bun
echo "Installing bun..."
curl -fsSL https://bun.sh/install | bash

# 4b. Install Node via fnm (replaces nvm)
echo "Installing Node via fnm..."
fnm install 24
fnm default 24
eval "$(fnm env --use-on-cd --shell bash)"
if ! grep -q "# dotfiles: fnm" ~/.zshrc 2>/dev/null; then
    cat >> ~/.zshrc <<'FNM_EOF'

# dotfiles: fnm (replaces nvm)
eval "$(fnm env --use-on-cd --shell zsh)"
nvm() {
  case "$1" in
    ls|list) shift; fnm list "$@" ;;
    alias)
      if [[ $2 == default && -n $3 ]]; then fnm default "$3";
      elif [[ $2 == default ]]; then fnm current;
      else echo "nvm shim: only 'nvm alias default [version]' supported" >&2; return 1; fi ;;
    uninstall|remove|rm) shift; fnm uninstall "$@" ;;
    -v|--version) fnm --version ;;
    *) fnm "$@" ;;
  esac
}
FNM_EOF
fi

# 5. Install Kiro CLI
echo "Installing Kiro CLI..."
curl -fsSL https://cli.kiro.dev/install | bash

# 6. Configure git
echo "Configuring git..."
git config --global user.name "Kenneth Coffie"
git config --global user.email "markcoffiekenneth@gmail.com"

# 7. Configure railway
echo "Configuring railway (login)..."
railway login

# 8. Configure SSH
echo "Configuring SSH (generating key, adding to agent)..."
mkdir -p ~/.ssh
chmod 700 ~/.ssh
if [[ ! -f ~/.ssh/id_ed25519 ]]; then
    ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)" -f ~/.ssh/id_ed25519 -N ""
else
    echo "SSH key ~/.ssh/id_ed25519 already exists; skipping ssh-keygen."
fi
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519

# 9. Generate shell configuration files
echo "Updating ~/.zshrc with custom paths and completions..."
if ! grep -q "# dotfiles: install.sh PATH and tools" ~/.zshrc 2>/dev/null; then
    cat >> ~/.zshrc <<EOF
# dotfiles: install.sh PATH and tools
export PATH=\$PATH:/usr/local/bin
export PATH=\$PATH:$(brew --prefix postgresql@18)/bin
eval "\$(zoxide init zsh)"
eval "\$(fzf --zsh)"
EOF
fi

# 10. Install inshellisense (IDE-style shell autocomplete)
# Must be the last interactive snippet appended to ~/.zshrc.
echo "Installing inshellisense..."
npm install -g @microsoft/inshellisense
if ! grep -q "inshellisense" ~/.zshrc 2>/dev/null; then
    is init zsh >> ~/.zshrc
fi

# 11. Set default shell to ZSH if not already set
if [[ "$SHELL" != "/bin/zsh" ]]; then
    echo "Setting default shell to ZSH..."
    chsh -s /bin/zsh
else
    echo "Default shell is already ZSH."
fi


# Set computer name (as done via System Preferences → Sharing)
sudo scutil --set ComputerName "Kenny Coffie"
sudo scutil --set HostName "kennymark"
sudo scutil --set LocalHostName "kennymark"

# 12. Configure macOS settings
echo "Configuring macOS settings..."
echo "Setting iOS Simulator screenshot location..."
defaults write com.apple.iphonesimulator "ScreenShotSaveLocation" -string "~/Pictures/Simulator Screenshots"
echo "Setting Dock size..."
defaults write com.apple.dock "tilesize" -int "55"
echo "Disabling recent applications in Dock..."
defaults write com.apple.dock "show-recents" -bool "false"
echo "Setting screenshot format to PNG..."
defaults write com.apple.screencapture "type" -string "png"
echo "Disabling shadow in screenshots..."
defaults write com.apple.screencapture "disable-shadow" -bool "true"
echo "Showing hidden files in Finder..."
defaults write com.apple.finder AppleShowAllFiles -bool true
echo "Showing file extensions in Finder..."
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
echo "Showing path bar in Finder..."
defaults write com.apple.finder ShowPathbar -bool true
echo "Showing status bar in Finder..."
defaults write com.apple.finder ShowStatusBar -bool true
echo "Disabling sound effects on boot..."
sudo nvram SystemAudioVolume=" "
echo "Enabling Dock autohide..."
defaults write com.apple.dock autohide -bool true
echo "Setting Dock autohide animation speed..."
defaults write com.apple.dock autohide-time-modifier -float 0.15

###############################################################################
# Trackpad, mouse, keyboard, Bluetooth accessories, and input                 #
###############################################################################

# Trackpad: enable tap to click for this user and for the login screen
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Save to disk (not to iCloud) by default
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false

echo "Restarting Finder and Dock to apply changes..."
killall Finder || true
killall Dock || true

echo "Installation complete."
