# Dotfiles

macOS shell + AI-agent (Claude Code, Codex) config, shared across machines.
No secrets and no machine-specific values are tracked; both live in gitignored files.

## Quick start

```bash
git clone https://github.com/igmarin/dotfiles.git ~/Developer/Personal/dotfiles
cd ~/Developer/Personal/dotfiles
./setup.sh --dry-run        # print every action, change nothing
./setup.sh                  # works from any clone location
$EDITOR ~/.zsh/keys.zsh     # paste real keys (never committed)
$EDITOR ~/.zsh/local.zsh    # machine-specific aliases (never committed)
exec zsh
```

## Prerequisites

Install first: [Homebrew](https://brew.sh), [oh-my-zsh](https://ohmyz.sh), `mise`, `zoxide`, and for vim `fzf` and `ripgrep` (`brew install fzf ripgrep`).
Optional (guarded, skipped if missing): `podman`, `bun`, `mlx-lm`, `graphify`.

## What `setup.sh` does

1. Copies `.zsh/*` to `~/.zsh/` and `.zshrc` to `~/.zshrc` (only files that differ; the old copy goes to `.bak`)
2. Creates `~/.zsh/keys.zsh` and `~/.zsh/local.zsh` from their templates if missing (never overwrites)
3. Links `agents/AGENTS.md` to `~/.agents/AGENTS.md`, `~/.codex/AGENTS.md` and `CLAUDE.md` in `~/.claude` and every `~/.claude-*` dir; links `claude/settings.json` into the same dirs; removes the `~/AGENTS.md` symlink
4. Installs the skills in `agents/skills.txt` into `~/.agents/skills`: own repos are cloned to `$SKILLS_SRC` (default `~/.agents/src`, install-only clones fast-forwarded to `main` on every run, so a branch switch in a dev checkout never changes live skills) and symlinked; real skill dirs in `~/.claude*/skills` move to `~/.agents/skills-pruned/` and become links; `synced` (Claude app org-sync) is never touched; third-party skills are installed with `npx skills add` or their own installer (`graphify install`, `rex skill setup`) when missing
5. Moves any `~/.agents/skills` entry not in `skills.txt` to `~/.agents/skills-pruned/` (never deletes), and trims `~/.agents/.skill-lock.json` to the `npx:` skills (old copy to `.skill-lock.json.bak`)
6. In each `~/.claude*/skills`: one symlink per listed skill, removes symlinks to unlisted skills, moves real dirs to `skills-pruned/<config>-<name>` (only once every listed skill is installed)
7. Links `.vimrc` to `~/.vimrc` (edits in vim land in the repo), creates `~/.vim/undo`, installs vim-plug 0.15.0 if missing, and runs a headless `PlugInstall` (missing plugins only; update with `:PlugUpdate`). `~/.vim/undo` and `~/.viminfo` are history and never tracked
8. Links `bin/agent-review` into `~/.local/bin`
9. Moves any existing real file it would replace to `<name>.bak`

Re-running is safe. Since `.zsh/` and `.zshrc` are copies, re-run `setup.sh` after editing them here.

Notes:
- A fresh clone of a skill repo's `main` lacks skills that are still on an open branch; `setup.sh` prints `skip <skill>` for those until the PR merges, and prunes nothing while any listed skill is missing.
- rex is installed with `rex skill setup --agent codex` (skill into `~/.agents/skills`, hook into `~/.codex/hooks.json`); its Claude hook already lives in `claude/settings.json`. Running plain `rex skill setup` would write into the linked settings file; check `git diff` if you do.
- `npx skills update -g` is safe only after `setup.sh` has trimmed the npx lock to the `npx:` skills; before that it may reinstall pruned skills or write through the symlinks into the skill clones. Own skills update by rerunning `setup.sh`.
- Third-party skills that exist as real dirs in a `~/.claude*/skills` dir (graphify, impeccable, rex on older installs) are left alone and printed; delete them by hand to get the shared symlink.
- Replacing a live `settings.json` drops its machine-specific keys (hooks with absolute paths, statusLine, telemetry env). See `docs/settings-migration.md`.

## Structure

```
.zshrc                  entry point: sources ~/.zsh/*.zsh, bun, mise, starship, direnv, zoxide
.zsh/
  env.zsh               environment variables
  path.zsh              PATH, pkg-config, podman socket, bun (brew prefix auto-detected)
  oh-my-zsh.zsh         oh-my-zsh setup
  aliases.zsh           shared aliases (incl. claude-work / claude-personal)
  mlx.zsh               local MLX LLM server helpers
  keys.zsh.template     API key placeholders        -> copy to keys.zsh   (gitignored)
  local.zsh.template    host/user-specific aliases  -> copy to local.zsh  (gitignored)
agents/AGENTS.md        global agent rules          -> ~/.agents, ~/.codex, ~/.claude*/CLAUDE.md
agents/skills.txt       pinned skill list           -> ~/.agents/skills, ~/.claude*/skills
claude/settings.json    portable Claude settings    -> ~/.claude*/settings.json
bin/agent-review        local ocr review wrapper    -> ~/.local/bin
docs/                   agent-workflow.md (design), settings-migration.md
AGENTS.md / CLAUDE.md   rules for agents working in this repo
setup.sh                bootstrap
```

## Rules for this repo

- **Secrets:** real keys only in `~/.zsh/keys.zsh`. Templates hold `YOUR_…` placeholders.
- **No hardcoded paths:** use `$HOME`, `$(brew --prefix)`, or derive from the script location. Put hostnames and usernames in `local.zsh`.
- **Before committing:** `git diff --cached | grep -nEi 'sk-|ghp_|hf_|token=|key='` should show only placeholders.
- GitHub push protection is on; if it blocks a push, remove the secret from history rather than allowing it.

## AI agents (Claude Code + Codex)

- `agents/AGENTS.md` is the one global instruction file: always-on rules (ponytail, ADHD output, candor, autonomy), the `intake` -> `heads-down` -> `ship-gate` workflow, gates, search order, secrets. Design: `docs/agent-workflow.md`.
- `claude/settings.json` is the portable subset: model, plugins, rex hook, and deny rules for `.env*`, `~/.ssh`, `~/.aws`, `keys.zsh` and force-pushes. Both accounts (`claude-work`, `claude-personal`) use it.
- Machine-specific hooks, statusLine and telemetry stay out of the repo, in `<config dir>/settings.machine.json`; the `claude` shell function loads it with `--settings`. `docs/settings-migration.md` lists the keys.
- `agent-review [--from origin/<base>]` runs an ocr review with Claude Opus 5.5 in any repo (needs `OCR_CLAUDE_SVC_TOKEN`). A repo's own `scripts/ocr-review.sh` wins.
- Because they are symlinks, tools that edit `~/.claude/CLAUDE.md` or `settings.json` (CodeGraph, rex) change the repo file; review with `git diff` before committing.

## MLX helpers

`graphify-mlx {init|extract|update}` starts a local MLX server, runs graphify, then stops the server.
Model is `$OPENAI_MODEL` if set, otherwise auto-detected by CPU architecture (`detect_mlx_model` in `.zsh/mlx.zsh`).
`mlx-on-demand [model] [port] [tokens]` runs the server alone.

## Troubleshooting

- **Push blocked by secret scanning:** `git rm --cached <file>`, add it to `.gitignore`, amend or rewrite the commit that added it, then rotate the key if it was ever pushed.
- **Slow shell start:** `brew --prefix` and `podman machine inspect` run at startup; both are guarded and cached in `HOMEBREW_PREFIX` where possible.
