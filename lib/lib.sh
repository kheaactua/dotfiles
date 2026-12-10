# shellcheck shell=bash

# Requires ${DOTFILES_DIR:-${HOME}/dotfiles}
# Source after "${DOTFILES_DIR:-${HOME}/dotfiles}/detect_platform.dot"
# One day I'll convert this to pwsh so it can run on Windows as well.

function dotfiles_hostname() {
  hostname | tr '[:upper:]' '[:lower:]'
}

function symlink()
{
  local -r target=${1}; shift
  local -r link=${1}; shift
  local force=${1:-0}

  if [[ "0" != "${force}" ]]; then
    force=1
  fi

  local flags="-s"
  if [[ 0 != ${force} ]]; then
    flags="${flags}f"
  fi

  if [[ ! -e "${link}" || 1 == ${force} ]]; then
    ln ${flags} "${target}" "${link}"
  fi
}

function _dotfiles_check_if_fonts_are_installed()
{
  local home=${1:-${HOME}};
  local font_name=${2:-"Powerline"}

  find "${home}/.local/share/fonts" -type f | grep -i --color=none "${font_name}" > /dev/null 2>&1
  if [[ $? == 0 ]]; then
    return 0
  else
    return 1
  fi
}

function dotfiles_install_powerline_fonts()
{
  local home=${1:-${HOME}};
  local tmp=${2:-"$(mktemp -d)"}

  if [[ $HOME == *com.termux* ]]; then
    echo "Avoiding install on termux"
    return
  fi

  # For now at least, don't install powerline fonts on termux
  mkdir -p "${home}/.local/share/fonts"

  # Install fonts
  if _dotfiles_check_if_fonts_are_installed "${home}" "Powerline"; then
    echo "Powerline fonts already installed"
  else
    if [[ ! -e "${tmp}/powerline_fonts" ]]; then
      git clone https://github.com/powerline/fonts.git "${tmp}/powerline_fonts"
    fi
    "${tmp}/powerline_fonts/install.sh"
  fi

  # apt-get install ttf-ancient-fonts -y
  # install http://input.fontbureau.com/download/  and http://larsenwork.com/monoid/ Hack the powerline font install script to mass install

  # Install nerd-fonts
  if _dotfiles_check_if_fonts_are_installed "${home}" "NerdFonts"; then
    if [[ ! -e "${tmp}/nerd_fonts/nerd_fonts" ]]; then
      git clone https://github.com/ryanoasis/nerd-fonts "${tmp}/nerd_fonts"
    fi
    "${tmp}/nerd_fonts/install.sh Meslo"
  fi
}

function dotfiles_install_cargo()
{
  local home=${1:-${HOME}}

  # Not using stow here because there's no point.  There are no config files in here.
  symlink "${DOTFILES_DIR:-${HOME}/dotfiles}/cargo" "${home}/.cargo"

  source "${DOTFILES_DIR:-${HOME}/dotfiles}/cargo/env"
  if ! _exists rustup; then
    echo "Cargo configuration files are setup, but rustup is not installed.  To install it, run:"
    echo "  curl https://sh.rustup.rs -sSf | sh"
    echo
    echo "Then, toolchains from ~/.cargo/config can be installed by running (example)"
    echo "  rustup target add aarch64-linux-android armv7-linux-androideabi i686-linux-android"
    return 1
  fi

  # Crates raise their minimum rustc over time, so a stale toolchain makes
  # `cargo install` fail
  rustup update stable
}

function dotfiles_install_cargo_crates()
{
  local -a crates=( ripgrep du-dust fd-find bob-nvim )

  _exists cargo || return 1
  # --locked builds with the versions the crate was released with
  cargo install --locked "${crates[@]}"
}


# function dotfiles_install_docker_config()
# {
#   local home=${1:-${HOME}}
#   local dotfiles_secret_dir=${2:-${DOTFILES_DIR:-${HOME}/dotfiles}/dotfiles-secret}

#   if [[ -e "${dotfiles_secret_dir}" && -e "${home}/.docker" && ! -e "${home}/.docker/config.json" ]]; then
#     symlink "${dotfiles_secret_dir}/docker" "${home}/.docker"
#   fi
# }

# True if sudo can run without prompting (passwordless rule or a cached
# credential), so callers never block waiting for a password.
function dotfiles_can_sudo()
{
  _exists sudo && sudo -n true 2>/dev/null
}

function dotfiles_install_tpm()
{
  local home=${1:-${HOME}}

  if [[ ! -e "${home}/.tmux/plugins/tpm" ]] && _exists tmux; then
    echo "installing tmux"
    mkdir -p "${home}/.tmux/plugins"
    git clone https://github.com/tmux-plugins/tpm "${home}/.tmux/plugins/tpm"
  fi
}

function dotfiles_install_zplug()
{
  local home=${1:-${HOME}}
  local tmp=${2:-$(mktemp -d)}

  if [[ ! -e "${home}/.zplug" ]]; then
    if [[ "1" == "$(detect_docker)" ]]; then
      git_proxy_args=""
      if [[ "" != "${http_proxy}" ]]; then
        git_proxy_args="--config=http.proxy=${http_proxy}"
      fi
      git clone ${git_proxy_args} https://github.com/zplug/zplug.git "${home}/.zplug"
      if [[ $? != 0 ]]; then
        echo "Couldn't clone zplug repo.  Is there a proxy blocking it?  Proxy env is:"
        env | grep -i proxy
      fi
    else
      curl -sL --proto-redir -all,https https://raw.githubusercontent.com/zplug/installer/master/installer.zsh > "${tmp}/install_zplug.sh"
      if [[ $? == 0 ]]; then
        zsh "${tmp}/install_zplug.sh"
      else
        echo "Couldn't download zplug installer.  Is there a proxy blocking it?  Proxy env is:"
        env | grep -i proxy
      fi
    fi
  fi
}

function dotfiles_install_i3_config()
{
  local -r lower_hostname=$(dotfiles_hostname)
  local i3_dir=${1:-${DOTFILES_DIR:-${HOME}/dotfiles}/stow/i3/.config/i3}
  symlink "${i3_dir}/0-config.${lower_hostname}.i3" "${i3_dir}/config" 1
}

function dotfiles_install_i3()
{
  local home=${1:-${HOME}}
  if _exists i3; then
    local -r i3_config_dir="${DOTFILES_DIR:-${HOME}/dotfiles}/stow/i3/.config/i3"
    if [[ ! -e "${i3_config_dir}" ]]; then
      echo "Error: i3 config dir ${i3_config_dir} doesn't exist" >&2
      return 1
    fi

    dotfiles_install_i3_config "${i3_config_dir}"

    # Create a "host.sh" symlink with the appropriate screen layout
    symlink "${DOTFILES_DIR:-${HOME}/dotfiles}/stow/screenlayout/.screenlayout/$(dotfiles_hostname).sh" "${home}/.screenlayout/host.sh" 1
  fi
}

# deleted dotfiles_install_kotlin_language_server()

function dotfiles_install_sdkman()
{
  curl -s "https://get.sdkman.io" | bash
}

function dotfiles_setup_ssh_config()
{
  local -r home=${1:-${HOME}};
  local -r ssh_dir="${home}/.ssh"
  local -r ssh_config="${ssh_dir}/config"
  # ssh/config is shared by every secret repository; config.d holds the
  # host specific files that dotfiles_secret_link_ssh_config links in.
  local -r include_shared='Include ~/dotfiles/dotfiles-secret-*/ssh/config'
  local -r include_hosts='Include ~/.ssh/config.d/*'

  if [[ ! -e "${ssh_dir}" ]]; then
    mkdir "${ssh_dir}" && chmod 700 "${ssh_dir}"
  fi

  if [[ ! -e "${ssh_config}" ]]; then
    cat <<TOHERE > "${ssh_config}"
${include_shared}
${include_hosts}

# vim: ts=4 sw=4 sts=0 expandtab ft=sshconfig
TOHERE
  elif grep -q '^Include ~/dotfiles/dotfiles-secret/\*/ssh/config$' "${ssh_config}"; then
    # Migrate from the single dotfiles-secret layout
    local tmp
    tmp="$(mktemp)"
    { echo "${include_shared}"; echo "${include_hosts}"; grep -v '^Include ~/dotfiles/dotfiles-secret/\*/ssh/config$' "${ssh_config}"; } > "${tmp}"
    cat "${tmp}" > "${ssh_config}"
    rm -f "${tmp}"
  fi
}

function dotfiles_clone_submodules() {
  git -C "${DOTFILES_DIR}" submodule update --init
}

function dotfiles_install_npm() {
  local home=${1:-${HOME}}

  # nvm is a shell function, not a binary, so it is never on PATH in this
  # script: load it if it's installed, install it otherwise
  export NVM_DIR="${home}/.nvm"
  if [[ ! -s "${NVM_DIR}/nvm.sh" ]]; then
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
    if [[ ! -s "${NVM_DIR}/nvm.sh" ]]; then
      echo "Error: nvm installation failed" >&2
      return 1
    fi
  fi
  \. "${NVM_DIR}/nvm.sh"

  # LTS rather than "node" (latest), which can pull in an alpha that the
  # bundled npm doesn't support
  nvm install --lts || return 1
  nvm alias default 'lts/*'

  [[ -e "${HOME}/.npm_packages" ]] || mkdir -p "${HOME}/.npm_packages"

  # If this is the first npm install command, it'll complain that
  # ~/.npm_packageslib/ is missing, lets just ignore those
  # Sept 15 2025: Disabled this as it seems incompatible with a nvm install
  # npm config set prefix "${HOME}/.npm_packages" 2>&1 > /dev/null

  # This can take some time.  Updates nvm's npm, never the system one.
  npm install -g npm
}

function get_distro() {
  if grep -q "ID=ubuntu" /etc/os-release; then
    echo ubuntu
  elif grep -q "ID=arch" /etc/os-release; then
    echo arch
  else
    echo "Neither Ubuntu nor Arch Linux detected."
  fi
}

function is_ubuntu() {
  [[ "ubuntu" == "$(get_distro)" ]] && return 0;
}

function is_arch() {
  [[ "arch" == "$(get_distro)" ]] && return 0;
}

function dotfiles_install_fzf()
{
  local home=${1:-${HOME}}

  if [[ ! -e "${home}/.fzf" ]]; then
    git clone --depth 1 https://github.com/junegunn/fzf.git "${home}/.fzf" || return 1
  else
    git -C "${home}/.fzf" pull
  fi
  # --bin: only fetch/build the binary, and leave shell rc files alone (fish
  # gets its bindings from fzf.fish, and ~/.fzf/bin is added to PATH there)
  "${home}/.fzf/install" --bin
}

# Installs uv into ~/.local/bin if it is missing, otherwise updates it.  Uses
# Astral's standalone installer (no sudo, and distro packages are often old).
function dotfiles_install_uv()
{
  if ! _exists uv; then
    # Don't let the installer edit shell rc files; ~/.local/bin is already on PATH
    curl -LsSf https://astral.sh/uv/install.sh | UV_NO_MODIFY_PATH=1 sh
  elif ! uv self update; then
    # `self update` is refused for a uv installed by a package manager
    echo "uv was not updated (managed by a package manager?)"
  fi
}

function dotfiles_install_pyvenv()
{
  local home=${1:-${HOME}}
  # Lower case: the caller's VENVS is readonly, and bash refuses to shadow a
  # readonly variable with local
  local venvs="${2:-"${home}/.virtualenvs"}"

  if [[ "${DEFAULT_PYTHON_VENV:-undefined}" == "undefined" ]]; then
    DEFAULT_PYTHON_VENV="default"
  fi

  if ! _exists uv; then
    echo "Please install uv: https://docs.astral.sh/uv/getting-started/installation/"
  else

    if [[ ! -e "${venvs}/${DEFAULT_PYTHON_VENV}" ]]; then
      mkdir -p "${venvs}"
      echo "Creating virtual python environment ${DEFAULT_PYTHON_VENV}"
      uv venv "${venvs}/${DEFAULT_PYTHON_VENV}"
    fi
  fi
}

function dotfiles_setup_neovim_launcher()
{
  local home=${1:-${HOME}}

  # Check if bob/nvim is installed
  local nvim_path="${home}/.local/share/bob/nvim-bin/nvim"
  if [[ ! -x "${nvim_path}" ]]; then
    echo "Neovim not found at ${nvim_path}, skipping launcher setup"
    return 0
  fi

  # Create applications directory if it doesn't exist
  local apps_dir="${home}/.local/share/applications"
  mkdir -p "${apps_dir}"

  # Create wrapper script for clipboard support
  local wrapper_script="${home}/.local/bin/nvim-desktop"
  mkdir -p "${home}/.local/bin"
  cat > "${wrapper_script}" <<WRAPPER
#!/bin/bash
# Wrapper script to launch Neovim with proper clipboard environment

# Get the current display from the session
if [ -z "\$DISPLAY" ]; then
    export DISPLAY=:0
fi

# Launch Neovim
exec ${nvim_path} "\$@"
WRAPPER
  chmod +x "${wrapper_script}"

  # Create desktop entry
  local desktop_file="${apps_dir}/nvim.desktop"
  cat > "${desktop_file}" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Neovim
Comment=Hyperextensible Vim-based text editor
Icon=nvim
Exec=${wrapper_script}
Terminal=true
Categories=Development;TextEditor;
MimeType=text/plain;text/x-moc;text/x-c++src;text/x-chdr;text/x-csrc;text/x-java;text/x-makefile;text/x-python;text/x-sh;
Keywords=Text;Editor;
EOF

  chmod +x "${desktop_file}"

  # Update desktop database if the command is available
  if _exists update-desktop-database; then
    update-desktop-database "${apps_dir}" 2>/dev/null || true
  fi

  echo "Neovim launcher created at ${desktop_file}"
}

function setup_local_tmp() {
  echo <<TOHERE
Install the following:

# Type Path              Mode UID GID Age Argument
v     /home/matt/tmp     1777 -    -    mM:20d

to /etc/tmpfiles.d/home-tmp.conf

Run it on demand with: sudo systemd-tmpfiles --clean
TOHERE
}


# Stow a package.  A plain file in the way (stow refuses to replace anything
# that isn't a link or directory) is moved into backup_dir, keeping its path
# relative to home, and the stow is retried.
function dotfiles_stow_package()
{
  local -r stow_dir="${1}"
  local -r home="${2}"
  local -r pkg="${3}"
  local -r backup_root="${4:-${home}/.dotfiles_backup}"

  local output
  output="$(stow -d "${stow_dir}" -t "${home}" "${pkg}" 2>&1)" && return 0

  local -a conflicts=()
  local target
  while IFS= read -r target; do
    conflicts+=("${target}")
  done < <(sed -nE 's/.*over existing target (.*) since neither a link nor a directory.*/\1/p' <<< "${output}")

  if [[ ${#conflicts[@]} -eq 0 ]]; then
    echo "WARNING! stowing ${pkg} failed:" >&2
    echo "${output}" >&2
    return 1
  fi

  local backup
  for target in "${conflicts[@]}"; do
    backup="${backup_root}/${target}.$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$(dirname "${backup}")"
    echo "stow ${pkg}: moving ~/${target} to ${backup}"
    mv "${home}/${target}" "${backup}" || return 1
  done

  stow -d "${stow_dir}" -t "${home}" "${pkg}"
}

# vim: ts=2 sw=2 sts=0 ff=unix expandtab ft=sh :
