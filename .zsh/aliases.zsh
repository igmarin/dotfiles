# System management
alias systemup="brew update && brew upgrade && brew autoremove && brew cleanup && brew doctor && mise upgrade && uv tool upgrade --all"

# macOS caffeine
alias wakeup="caffeinate -u -t 5"
alias xerj-reindex="~/.local/bin/xerj-reindex"

# Podman alias
alias docker=podman

# Claude accounts: separate logins, same config (setup.sh links both dirs to this repo)
alias claude-personal='CLAUDE_CONFIG_DIR="$HOME/.claude-personal" claude'
alias claude-work='CLAUDE_CONFIG_DIR="$HOME/.claude-work" claude'
alias fabrikmsta-work='CLAUDE_CONFIG_DIR="$HOME/.claude-work" fabrikmsta'
# settings.json is the shared repo file; machine-only keys (absolute-path hooks, statusLine)
# go in <config dir>/settings.machine.json, loaded with --settings when present.
claude() {
  local f="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.machine.json"
  if [ -f "$f" ]; then command claude --settings "$f" "$@"; else command claude "$@"; fi
}
# Claude desktop app: one instance per account
alias claude-app-personal='open -n -a Claude --args --user-data-dir="$HOME/Library/Application Support/Claude-personal"'
alias claude-app-work='open -n -a Claude --args --user-data-dir="$HOME/Library/Application Support/Claude-work"'

# Machine-specific aliases (SSH hosts, usernames) live in ~/.zsh/local.zsh (not in git)
