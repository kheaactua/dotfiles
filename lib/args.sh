#!/bin/bash
# shellcheck disable=SC2034  # skip_* and h are globals read by setup_dotfiles.sh
# Argument parsing for setup_dotfiles.sh.
#
# Usage: parse_args "$@"
#
# Profiles (the last one given wins; the default is --stow):
#   --stow     only (re)stow the packages; nothing is installed or updated
#   --small    stow plus the light setup (ssh config, zplug, npm), no installs
#   --full     everything, for a new system
#   --update   update tools (submodules, npm, cargo); no stowing
#
# Other options:
#   --home DIR           use DIR instead of $HOME
#   --skip NAME          also skip a step, repeatable, handy when debugging.
#                        NAME is one of: apt powerline python-venv fzf tmux
#                        submodules zplug rofi i3 gnupg cargo npm uv stow
#   --install-powerline  also install the powerline fonts (off in every profile)
#
# Results are plain globals (skip_*), read by setup_dotfiles.sh.

function _dotfiles_apply_profile()
{
  # Everything runs unless a profile says otherwise
  skip_apt=0 skip_python_venv=0 skip_fzf=0 skip_tmux=0 skip_submodules=0
  skip_zplug=0 skip_rofi=0 skip_i3=0 skip_gnupg=0 skip_cargo=0 skip_npm=0 skip_uv=0
  skip_stow=0

  case "$1" in
  full)
    ;;
  small)
    skip_apt=1 skip_tmux=1 skip_fzf=1 skip_python_venv=1 skip_submodules=1
    skip_rofi=1 skip_gnupg=1 skip_cargo=1 skip_uv=1
    ;;
  stow)
    skip_apt=1 skip_tmux=1 skip_fzf=1 skip_python_venv=1 skip_submodules=1
    skip_cargo=1 skip_npm=1 skip_uv=1
    ;;
  update)
    skip_apt=1 skip_tmux=1 skip_fzf=1 skip_python_venv=1 skip_zplug=1
    skip_rofi=1 skip_i3=1 skip_gnupg=1 skip_stow=1
    ;;
  esac
}

function parse_args()
{
  local profile="stow"
  local -a skips=()

  skip_powerline=1
  h="${HOME}"

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --stow|--small|--full|--update)
      profile="${1#--}"
      ;;
    --home)
      [[ -n "$2" ]] || { echo "--home needs a directory" >&2; exit 1; }
      h="$2"
      shift
      ;;
    --skip)
      [[ -n "$2" ]] || { echo "--skip needs a step name" >&2; exit 1; }
      skips+=("$2")
      shift
      ;;
    --install-powerline)
      skip_powerline=0
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Usage: $(basename "$0") [--stow|--small|--full|--update] [--home DIR] [--skip STEP]... [--install-powerline]" >&2
      exit 1
      ;;
    esac
    shift
  done

  _dotfiles_apply_profile "${profile}"

  local s
  for s in "${skips[@]}"; do
    case "${s}" in
    apt|powerline|python-venv|fzf|tmux|submodules|zplug|rofi|i3|gnupg|cargo|npm|uv|stow)
      eval "skip_${s//-/_}=1"
      ;;
    *)
      echo "Unknown step to skip: ${s}" >&2
      exit 1
      ;;
    esac
  done

  echo "Profile: ${profile}"
}
