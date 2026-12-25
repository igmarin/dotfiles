# dotfiles

Personal shell + AI-agent config. Read by Codex, and by Claude Code via `CLAUDE.md`.

## Layout
- `.zshrc`, `.zsh/*.zsh` — shell config, copied to `~/.zsh` by `setup.sh`
- `agents/AGENTS.md` — global agent rules, linked to `~/.agents/`, `~/.codex/` and `CLAUDE.md` in every `~/.claude*` dir
- `agents/skills.txt` — pinned skill list (`profile:<name>`, `<repo>/<skill>`, `npx:`, `cmd:` lines); `setup.sh` installs it into `~/.agents/skills` and `~/.claude*/skills`
- `claude/settings.json` — portable Claude settings, linked into every `~/.claude*` dir
- `claude/agents/*.md` — Claude subagents, linked into `~/.claude*/agents`; `chore` runs simple chores on Haiku
- `.vimrc` — vim config, linked to `~/.vimrc`; `setup.sh` bootstraps vim-plug and installs missing plugins. Never track `~/.vim/undo` or `~/.viminfo` (history; can hold secrets)
- `bin/agent-review` — ocr review wrapper, linked into `~/.local/bin`
- `bin/rubocop-hook` — Claude `PostToolUse` hook, linked into `~/.local/bin`; lints the edited Ruby file
- `docs/` — `agent-workflow.md` (design), `settings-migration.md`

## Rules
- NEVER commit secrets. Real keys live only in `~/.zsh/keys.zsh` (gitignored). `.zsh/keys.zsh.template` holds `YOUR_…` placeholders only.
- Before any commit: `git diff --cached | grep -nEi 'sk-|ghp_|hf_|token=|key='` and confirm nothing real appears.
- Never read or print `.zsh/keys.zsh`; mask values if you must inspect it.
- `setup.sh` stays idempotent, backs up anything it replaces (`*.bak`), and every change goes through `run` so `--dry-run` covers it. Check: `bash -n setup.sh && ./setup.sh --dry-run`.
- No absolute `/Users/...` paths in tracked files; use `$HOME` or `~`.
- No force-push or history rewrite without explicit user approval.
- `agents/AGENTS.md` stays under 4 KB: inline the always-on rules; point to skills for everything else.
