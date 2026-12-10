#!/bin/bash
# shellcheck disable=SC2155,SC2154  # SC2154: skip_* are set by parse_args (lib/args.sh)

# This script used to attempt to use dotfiles from the windows partition if
# this was running on the WSL (if WINHOME was defined), however this just
# causes more headaches than it solves
#
# Additional packages for i3 window manager (Arch Linux):
#   sudo pacman -S dex numlockx xss-lock
#   Note: xautolock not available in official repos, use AUR if needed
#
declare h="${HOME}"

declare -r DOTFILES_DIR="$( cd "$(dirname "$0")" >/dev/null 2>&1 || exit 1 ; pwd -P )"
source "${DOTFILES_DIR}/lib/detect_platform.sh"
source "${DOTFILES_DIR}/lib/rclib.sh"
source "${DOTFILES_DIR}/lib/lib.sh"
source "${DOTFILES_DIR}/lib/secret.sh"
source "${DOTFILES_DIR}/lib/args.sh"

parse_args "$@"

echo "Using home: ${h}"

declare -r backup_dir="${h}/.dotfiles_backup"
declare -r VENVS="${h}/.virtualenvs"

# First ensure that the submodules in this repo
# are available and up to date:
if [[ ! "1" == "${skip_submodules}" ]]; then
  dotfiles_clone_submodules
fi

# This is a public repo: force the personal identity locally (overriding any
# global/work includeIf identity) and install the pre-commit hooks that guard it.
git -C "${DOTFILES_DIR}" config user.email "matthew.g.russell@gmail.com"
if _exists pre-commit; then
  (cd "${DOTFILES_DIR}" && pre-commit install)
else
  echo "WARNING: pre-commit not found; hooks not installed (pip install pre-commit)"
fi

cd "${h}" || exit 1

#
# TODO deal with Windows Terminal, PS, etc, files
# TODO Create a function to mkdir.. I do that a lot here.
#

if [[ "1" != "${skip_apt}" ]]; then
  if ! dotfiles_can_sudo; then
    echo "WARNING: sudo needs a password (run 'sudo -v' first); skipping package install"
  else
    pkgs=(curl stow git rlwrap pinentry-gnome3 pinentry-curses pinentry-tty rofi autorandr)
    is_ubuntu && sudo apt-get install -qy "${pkgs[@]}" environment-modules pass \
      git-remote-gcrypt golang-docker-credential-helpers
    is_arch   && sudo pacman -S --noconfirm "${pkgs[@]}" which inetutils rofi-pass
  fi
fi

# TODO
# Other things to setup that aren't handled
# bash won't stow on a new system because .bashrc exists by default
# git-remote-gcrypt and docker-credential-pass: installed from apt on Ubuntu,
#   but on Arch they are AUR only (git-remote-gcrypt, docker-credential-pass-bin)
# Installing rustup: curl https://sh.rustup.rs -sSf | sh
#   Add this to dotfiles_install_cargo
# rofi-pass on ubuntu.  https://github.com/carnager/rofi-pass and `sudo make`

#
# Declare the stows we want to install
declare -a stows;
stows+=(zsh bash bat vnc gdb neovim vim tmux git p10k env-modules procs rlwrap zellij screenlayout autorandr npm zoxide ripgrep kitty sway ccache fish polybar containers)

if [[ "1" != "${skip_powerline}" ]]; then
  dotfiles_install_powerline_fonts
else
  echo "Skipped installing powerline fonts"
fi

[[ "khea" == "$(hostname)" ]] && stows+=('xinit')

[[ "1" != "${skip_tmux}" ]] && _exists tmux && dotfiles_install_tpm "${h}"

_exists screen && stows+=('screen')
_exists sqlite3 && stows+=('sqlite')

if _exists vncserver || _exists tightvncserver; then
  stows+=('vnc')
fi

# Create a backup directory:
[[ -e "${backup_dir}" ]] || mkdir -p "${backup_dir}"

cd "$h" || exit 1

dotfiles_setup_ssh_config "${h}"

# I've mostly switched to Fish now, so I'd consider this deprecated.
# declare -r DFTMP="$(mktemp -d)"
# if [[ "1" != "${skip_zplug}" ]]; then
#   dotfiles_install_zplug "${h}" "${DFTMP}"
# else
#   echo "Skipped installing zplug"
# fi

if [[ "1" != "${skip_rofi}" ]]; then
  stows+=('rofi')
  # dotfiles_install_rofi "${h}"
  # dotfiles_install_rofipass "${h}"
else
  echo "Skipped installing rofi"
fi

# Make sure config directory exists
[[ -e "${h}/.config" ]] || mkdir -p "${h}/.config"

# Because sway points to i3, this doesn't fit well with stow.  I can remove the
# complexity once all my systems are using sway.
declare current_wm;
if [ "$XDG_SESSION_DESKTOP" = "sway" ] || [ "$DESKTOP_SESSION" = "sway" ]; then
  current_wm="sway"
elif [ "$XDG_SESSION_DESKTOP" = "i3" ] || [ "$DESKTOP_SESSION" = "i3" ]; then
  current_wm="i3"
fi

if [[ "1" != "${skip_i3}" ]]; then
  if [ "i3" == "${current_wm}" ]; then
    dotfiles_install_i3 "${h}"
    stows+=('i3')

    # Per-host lock screen colours (read by do_lock.sh).  Untracked so that
    # hostnames stay out of this public repo; only created if missing.
    lock_colours="${h}/.config/lock-colours"
    if [[ ! -e "${lock_colours}" ]]; then
      cat > "${lock_colours}" <<'EOF'
# Lock screen colour per host, read by ~/bin/do_lock.sh.
# One "<hostname glob> <theme>" per line, first match wins:
#   my-laptop     blue
#   work-*        green
# Themes: blue green purple orange teal red
# Hosts not listed here fall back to the defaults in do_lock.sh.
EOF
      chmod 600 "${lock_colours}"
    fi
  elif [ "sway" == "${current_wm}" ]; then
    # dotfiles_install_sway "${h}"
    stows+=('sway')
  fi
else
  echo "Skipped installing i3/sway"
fi

# Setup pwsh on linux
_exists pwsh && stows+=('pwsh')

_exists micasa && stows+=('micasa')

# Install fzf
if [[ "1" != "${skip_fzf}" ]]; then
  dotfiles_install_fzf "${h}"
else
  echo "Skipped installing fzf"
fi

# uv (install or update)
if [[ "1" != "${skip_uv}" ]]; then
  dotfiles_install_uv
else
  echo "Skipped installing uv"
fi

# Setup default virtualenv
if [[ "1" != "${skip_python_venv}" ]]; then
  dotfiles_install_pyvenv "${h}" "${VENVS}"
else
  echo "Skipped setting up python virtual environments"
fi

# GPG-Agent
if [[ "1" != "${skip_gnupg}" ]]; then
  stows+=('gnupg')
else
  echo "Skipped installing gnupg"
fi

if [[ ! -e "${h}/.ssh/tmp" ]]; then
  mkdir -p "${h}/.ssh/tmp"
  chmod 700 "${h}/.ssh"
fi

if [[ "1" != "${skip_stow}" ]]; then
  for s in "${stows[@]}"; do
    dotfiles_stow_package "${DOTFILES_DIR}/stow" "${h}" "${s}" "${backup_dir}"
  done
else
  echo "Skipped stowing"
fi

#
# Setup's that can or should occur after stow
#

# NPM packages
if [[ "1" != "${skip_npm}" ]]; then
  dotfiles_install_npm "${h}"
else
  echo "Skipping npm install"
fi

# Cargo
if [[ "1" != "${skip_cargo}" ]]; then
  dotfiles_install_cargo "${h}" && dotfiles_install_cargo_crates
else
  echo "Skipped installing cargo config"
fi

# Setup Neovim launcher (if bob/nvim is installed)
dotfiles_setup_neovim_launcher "${h}"

# Install every dotfiles-secret-<domain> repository present whose
# host-patterns match this host
[[ "1" != "${skip_stow}" ]] && dotfiles_secret_install_all "${h}"

# vim: ts=2 sw=2 sts=0 ff=unix et :
