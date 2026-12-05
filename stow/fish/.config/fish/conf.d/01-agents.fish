# Initialize SSH/GPG agents
# Functions are autoloaded from ~/.config/fish/functions/
_agent-check-file
if set -q SSH_CONNECTION; and set -q SSH_AUTH_SOCK
    # Remote session with an agent already available (e.g. forwarded): keep it
else if command -q gnome-keyring-daemon
    agent-init-keyring  # Use agent-init-gpg if you prefer GPG agent for SSH
end

# Set GPG_TTY for pinentry to work properly
set -gx GPG_TTY (tty)
