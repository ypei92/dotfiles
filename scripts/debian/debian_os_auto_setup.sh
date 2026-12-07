#!/bin/bash
set -euo pipefail

# Variables
NERDFONT="FiraCode"
NERDFONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/$NERDFONT.zip"
FONT_DIR_LINUX="$HOME/.local/share/fonts"
MAMBA_BIN_DIR="$HOME/.local/bin"
MAMBA_ROOT_PREFIX="$HOME/libraries/micromamba"
MAMBA_BASE_ENV="py314"
MAMBA_PYTHON_VERSION="3.14"

# Install system-level dependencies
sudo apt update
sudo DEBIAN_FRONTEND=noninteractive apt full-upgrade -y
sudo DEBIAN_FRONTEND=noninteractive apt install -y \
  vim-nox git tmux lsd unzip fontconfig yadm \
  python3 python3-dev pciutils cmake build-essential curl bzip2 wget

# Prepare folders
cd "$HOME"
mkdir -p projects packages libraries scripts "$FONT_DIR_LINUX"

# Install Nerd Font
source "$HOME/.bash-git-prompt/get_distro.sh"
echo "Installing nerd-font $NERDFONT on $DISTRO ..."
wget -qO "$FONT_DIR_LINUX/$NERDFONT.zip" "$NERDFONT_URL"
unzip -oq "$FONT_DIR_LINUX/$NERDFONT.zip" -d "$FONT_DIR_LINUX"
rm -f "$FONT_DIR_LINUX/$NERDFONT.zip"
fc-cache -fv

# Setup Vim
if [ ! -d "$HOME/.vim/bundle/Vundle.vim" ]; then
  git clone https://github.com/VundleVim/Vundle.vim.git "$HOME/.vim/bundle/Vundle.vim"
fi
vim --not-a-term +PluginInstall +qall </dev/null
python3 "$HOME/.vim/bundle/YouCompleteMe/install.py" --clangd-completer --verbose

# Setup Tmux (synchronous headless TPM plugin install)
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi
tmux new-session -d -s __tpm_install
"$HOME/.tmux/plugins/tpm/bin/install_plugins"
tmux kill-session -t __tpm_install

# Setup Micromamba for Python Dev
echo "Setup micromamba ..."
mkdir -p "$MAMBA_BIN_DIR" "$MAMBA_ROOT_PREFIX"
BIN_FOLDER="$MAMBA_BIN_DIR" \
PREFIX_LOCATION="$MAMBA_ROOT_PREFIX" \
INIT_YES="yes" \
CONDA_FORGE_YES="yes" \
bash <(curl -fsSL https://micro.mamba.pm/install.sh) < /dev/null
MAMBA_ROOT_PREFIX="$MAMBA_ROOT_PREFIX" "$MAMBA_BIN_DIR/micromamba" create -y \
  -n "$MAMBA_BASE_ENV" -c conda-forge "python=$MAMBA_PYTHON_VERSION" uv
if ! grep -qxF "micromamba activate $MAMBA_BASE_ENV" "$HOME/.bashrc"; then
  echo "micromamba activate $MAMBA_BASE_ENV" >> "$HOME/.bashrc"
fi
