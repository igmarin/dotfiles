# Dotfiles

My macOS shell, vim and AI-agent (Claude Code, Codex) config, kept identical on every machine by one script, `setup.sh`.
No secrets and no machine-specific values are tracked; both live in gitignored files.

```bash
git clone https://github.com/igmarin/dotfiles.git ~/Developer/Personal/dotfiles
cd ~/Developer/Personal/dotfiles
./setup.sh --dry-run        # print every action, change nothing
./setup.sh                  # works from any clone location
$EDITOR ~/.zsh/keys.zsh     # paste real keys (never committed)
$EDITOR ~/.zsh/local.zsh    # machine-specific aliases (never committed)
exec zsh
```

To update a machine: `git pull && ./setup.sh && exec zsh`. Re-running is safe.

## Prerequisites

- Required: [Homebrew](https://brew.sh), [oh-my-zsh](https://ohmyz.sh), `mise`, `zoxide` (`.zshrc` runs both without a guard).
- Skills: `git`, Node (`npx`) for the `npx:` lines in `agents/skills.txt`, and the `graphify` and `rex` CLIs for their `cmd:` lines. A failed install prints `install failed: <skill> (continuing)`.
- Vim: `vim`, `curl`, `fzf` and `ripgrep` (`brew install fzf ripgrep`). `.vimrc` adds `/opt/homebrew/opt/fzf` to the runtime path, which is the Apple Silicon Homebrew prefix.
- `agent-review`: `npm i -g @alibaba-group/open-code-review` and `OCR_CLAUDE_SVC_TOKEN` in `~/.zsh/keys.zsh`.
- Optional, skipped when missing: `starship`, `direnv`, `podman`, `bun`, `mlx-lm`.

## What `setup.sh` does

`setup.sh` runs five sections in this order. Every change goes through one `run` helper, so `--dry-run` prints all of them.

```mermaid
flowchart TD
  shell["1. shell: copy .zshrc and .zsh/*"]
  agents["2. link agents/AGENTS.md, claude/settings.json and claude/agents/"]
  install["3a. install skills from agents/skills.txt"]
  graphify["3b. mark graphify as explicit-only"]
  missing{"any own skill missing from its clone?"}
  prune["3c. move unlisted skills to ~/.agents/skills-pruned"]
  lock["3d. trim ~/.agents/.skill-lock.json to npx: skills"]
  claude["3e. link listed skills into each ~/.claude*/skills"]
  vim["4. vim: link .vimrc, vim-plug, PlugInstall"]
  bin["5. bin: link agent-review and rubocop-hook"]
  shell --> agents --> install --> graphify --> missing
  missing -- "no" --> prune --> lock --> claude
  missing -- "yes: prune nothing" --> claude
  claude --> vim --> bin
```

1. **shell**: copies `.zsh/*` to `~/.zsh/` and `.zshrc` to `~/.zshrc`, only files whose content differs. Creates `~/.zsh/keys.zsh` and `~/.zsh/local.zsh` from their templates if missing; never overwrites them.
2. **agent instructions and settings**: links `agents/AGENTS.md` to `~/.agents/AGENTS.md`, `~/.codex/AGENTS.md` and `CLAUDE.md` in every Claude config dir, and links `claude/settings.json` and each `claude/agents/*.md` into the same dirs. A Claude config dir is `~/.claude` plus any `~/.claude-*` dir that holds `.claude.json` or `settings.json`. Removes `~/AGENTS.md` if it is a symlink to `.agents/AGENTS.md`. First it prints a warning if `claude/settings.json`, `claude/agents/`, `agents/AGENTS.md` or `.vimrc` has uncommitted changes, since a tool may have written through the link; it changes nothing.
3. **skills**, from `agents/skills.txt`:
   - `<repo>/<skill>` lines: clones `github.com/igmarin/<repo>` into `$SKILLS_SRC` (default `~/.agents/src`) or runs `git pull --ff-only` on an existing clone, then links `skills/<skill>` into `~/.agents/skills`.
   - `profile:<name>` lines: clones or updates `agnostic-planning-skills` first, reads profile `<name>` (and the profiles it `extends`) from its `profiles.json` with perl `JSON::PP`, and handles each skill as a `<repo>/<skill>` line. A profile it cannot resolve counts as a missing skill, so nothing is pruned.
   - `npx:` lines run `npx skills add ... -g -a codex` and `cmd:` lines run their own installer, both only when the skill is not in `~/.agents/skills` yet.
   - Adds `disable-model-invocation: true` to `graphify/SKILL.md` on every run, because the graphify installer rewrites that file.
   - If every profile resolved and every own skill was found in its clone: moves unlisted entries in `~/.agents/skills` to `~/.agents/skills-pruned/` (never deletes) and drops non-`npx:` entries from `~/.agents/.skill-lock.json` (old copy kept as `.skill-lock.json.bak`). A failed `npx:` or `cmd:` install does not stop pruning.
   - In each `~/.claude*/skills`: one symlink per listed skill. When pruning, it also removes symlinks to unlisted skills and moves real dirs to `~/.agents/skills-pruned/<config>-<name>`. When an own skill is missing, it prints `left alone (real dir)` instead.
   - `synced` (the Claude app's org-sync folder) is never moved or replaced.
4. **vim**: links `.vimrc` to `~/.vimrc`, creates `~/.vim/undo`, downloads vim-plug 0.15.0 if missing, and runs a headless `PlugInstall`. That installs missing plugins only; update them with `:PlugUpdate`.
5. **bin**: links `bin/agent-review` and `bin/rubocop-hook` into `~/.local/bin`.

Any real file or dir that a link or copy would replace is moved to `<name>.bak` first (`<name>.bak.<timestamp>` if that is taken). Real skill dirs are the exception: they move to `~/.agents/skills-pruned/`.

`.zsh/` and `.zshrc` are copies, so re-run `setup.sh` after editing them here. `.vimrc`, `agents/AGENTS.md` and `claude/settings.json` are links, so edits made through `~` land in the repo.

### Skill updates

- Own skills (`profile:` and `<repo>/<skill>` lines) update when you re-run `setup.sh`. The clones in `~/.agents/src` are install-only: keep dev checkouts elsewhere, so a branch switch there never changes the live skills.
- Third-party skills update with `npx skills update -g`, but only after `setup.sh` has trimmed the npx lock. Before that, the update can reinstall pruned skills or write through the symlinks into the skill clones.
- `rex` is installed with `rex skill setup --agent codex`, which writes the skill to `~/.agents/skills` and its hook to `~/.codex/hooks.json`. The Claude hook is already in `claude/settings.json`. A plain `rex skill setup` writes into the linked settings file; check `git diff` if you run it.
- A skill repo whose `main` does not have a listed skill yet prints `skip <skill>: ... missing`, and `setup.sh` prunes nothing until it is there.

## Structure

```text
.zshrc                  entry point: sources ~/.zsh/*.zsh, then bun, mise, starship, direnv, zoxide
.zsh/
  env.zsh               environment variables, HOMEBREW_PREFIX by directory check
  path.zsh              PATH, pkg-config, podman socket, bun
  oh-my-zsh.zsh         oh-my-zsh setup
  aliases.zsh           aliases, claude-work / claude-personal, the claude() wrapper
  mlx.zsh               local MLX LLM server helpers
  keys.zsh.template     API key placeholders        -> ~/.zsh/keys.zsh   (gitignored)
  local.zsh.template    host/user-specific aliases  -> ~/.zsh/local.zsh  (gitignored)
.vimrc                  vim config and plugin list  -> ~/.vimrc
agents/AGENTS.md        global agent rules          -> ~/.agents, ~/.codex, ~/.claude*/CLAUDE.md
agents/skills.txt       pinned skill list           -> ~/.agents/skills, ~/.claude*/skills
claude/settings.json    portable Claude settings    -> ~/.claude*/settings.json
claude/agents/*.md      Claude subagents (chore)    -> ~/.claude*/agents
bin/agent-review        local ocr review wrapper    -> ~/.local/bin
bin/rubocop-hook        lint each edited Ruby file  -> ~/.local/bin
docs/agent-workflow.md  how the agent config fits together
docs/settings-migration.md  machine-specific Claude settings
AGENTS.md / CLAUDE.md   rules for agents working in this repo
setup.sh                bootstrap
```

`~/.vim/undo` and `~/.viminfo` hold edit history, which can include secrets. They stay out of the repo.

## AI agents

- `agents/AGENTS.md` is the one global instruction file for Claude Code, Codex and omp. How it, the skill list and the settings fit together: [docs/agent-workflow.md](docs/agent-workflow.md).
- `claude/settings.json` is shared by every Claude config dir, so `claude-work` and `claude-personal` differ only in their login and their `settings.machine.json`.
- Machine-only Claude keys (absolute-path hooks, `statusLine`, telemetry `env`) go in `<config dir>/settings.machine.json`: [docs/settings-migration.md](docs/settings-migration.md).
- `agent-review [--from origin/<base>]` runs an `ocr` review with `claude-opus-5-6` in any git repo. Its ocr config lives in `<git-dir>/ocr`, so `~/.opencodereview` is not used. `ship-gate` prefers a repo's own `scripts/ocr-review.sh` when one exists; `agent-review` never calls it, because that would run repo-controlled code with your API key.

## Rules for this repo

- Secrets: real keys only in `~/.zsh/keys.zsh`. Templates hold `YOUR_…` placeholders.
- No hardcoded paths: use `$HOME`, `$HOMEBREW_PREFIX`, or derive from the script location. Put hostnames and usernames in `local.zsh`.
- Before committing: `git diff --cached | grep -nEi 'sk-|ghp_|hf_|token=|key='` should show only placeholders.
- Check a `setup.sh` change with `bash -n setup.sh && ./setup.sh --dry-run`.
- GitHub push protection is on; if it blocks a push, remove the secret from history rather than allowing it.

## MLX helpers

- `graphify-mlx {init|extract|update} [target]` starts a local MLX server, runs graphify, then stops the server. The model is `$OPENAI_MODEL` if set, otherwise `detect_mlx_model` in `.zsh/mlx.zsh` picks one by CPU architecture.
- `mlx-on-demand [model] [port] [tokens]` runs the server alone. The model defaults to `$OPENAI_MODEL`, port 8080, 4096 tokens.

## Troubleshooting

- Push blocked by secret scanning: `git rm --cached <file>`, add it to `.gitignore`, amend or rewrite the commit that added it, then rotate the key if it was ever pushed.
- `git status` shows changes to `claude/settings.json` or `agents/AGENTS.md` you did not make: a tool wrote through the symlink in `~/.claude*`. See [docs/settings-migration.md](docs/settings-migration.md#tools-that-write-through-the-symlink).
- Slow shell start: `.zshrc` runs `mise`, `zoxide`, `starship` and `direnv` init on every start, and `path.zsh` runs `podman machine inspect` when podman is installed. `brew --prefix` does not run, because `env.zsh` sets `HOMEBREW_PREFIX` first.
