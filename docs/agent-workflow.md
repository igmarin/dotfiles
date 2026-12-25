# Agent setup

How this repo configures Claude Code and Codex the same way on every machine: one instruction file, one pinned skill list and one settings file, all linked by `setup.sh`.

The ticket-to-draft-PR workflow these skills run (`intake` → `heads-down` → `ship-gate`, with its stop gates) is documented once, in [agnostic-planning-skills](https://github.com/igmarin/agnostic-planning-skills#workflow). This page covers only how dotfiles installs it.

## Where each file lands

```mermaid
flowchart LR
  agentsmd["agents/AGENTS.md"]
  settings["claude/settings.json"]
  list["agents/skills.txt"]
  shared["~/.agents/AGENTS.md"]
  codex["~/.codex/AGENTS.md"]
  claudemd["~/.claude*/CLAUDE.md"]
  claudeset["~/.claude*/settings.json"]
  chore["claude/agents/chore.md"]
  claudeagents["~/.claude*/agents/chore.md"]
  src["~/.agents/src (own skill repos)"]
  third["npx: and cmd: installers"]
  skills["~/.agents/skills"]
  claudeskills["~/.claude*/skills"]
  agentsmd --> shared
  agentsmd --> codex
  agentsmd --> claudemd
  settings --> claudeset
  chore --> claudeagents
  list --> src --> skills
  list --> third --> skills
  skills --> claudeskills
```

The arrows through `~/.agents/src` and through the installers are installs: a `git clone` or `git pull`, then a symlink per skill for own skills; real dirs written by `npx skills add` or the `cmd:` installer for third-party skills. Every other arrow is a symlink. `~/.claude*` means `~/.claude` plus each `~/.claude-*` dir that holds `.claude.json` or `settings.json` (on the personal Mac: `~/.claude-work`, `~/.claude-personal`). Codex uses `~/.agents/skills` directly; each Claude config dir gets one link per listed skill.

Because these are symlinks, a tool that edits `~/.claude/CLAUDE.md` or `~/.claude/settings.json` edits the repo file. CodeGraph keeps its block in `agents/AGENTS.md` between `CODEGRAPH_START` and `CODEGRAPH_END` markers. For settings, see [Tools that write through the symlink](settings-migration.md#tools-that-write-through-the-symlink).

## Global instructions: `agents/AGENTS.md`

One file holds the rules every session gets:

- Always-on rules condensed from the `ponytail`, `i-have-adhd` and `candor` skills: smallest complete change, result first, no praise, no unchecked claims, act on reversible work.
- The three workflow steps and the definition of done.
- The stop gates, the code-search order (codegraph, then xerj, then grep), tool rules and secret rules.
- Precedence: these rules beat plugin skills such as superpowers' brainstorming and planning skills.

The rules are inlined instead of loading the three skills at the start of each session. Those three `SKILL.md` files total 13,989 bytes and cost a tool call per session and per subagent; `agents/AGENTS.md` must stay under 4 KB. The full skills still load when asked for by name.

`setup.sh` removes a `~/AGENTS.md` symlink to `.agents/AGENTS.md`, because it made every session started under `~` load the same file twice.

## Skills: `agents/skills.txt`

`agents/skills.txt` installs 33 skills: 24 from my own repos through one `profile:ruby-rails-rust` line, 7 `npx:` lines and 2 `cmd:` lines. `setup.sh` reads that profile from [agnostic-planning-skills/profiles.json](https://github.com/igmarin/agnostic-planning-skills/blob/main/profiles.json) on every run, so a skill added to the profile is installed on the next run without editing `skills.txt`. The `elixir-phoenix` profile is not installed.

| Group | Skills | When they load |
| --- | --- | --- |
| Workflow | `intake`, `heads-down`, `ship-gate` | A ticket, a build request, a bug, a review or red CI |
| Stack baselines | `rails-baseline`, `ruby-baseline`, `rust-essentials` | With `heads-down` and `ship-gate` when code in that stack changes |
| Rails and Ruby | `rails-engine`, `review-migration`, `security-check`, `implement-background-job`, `implement-authorization`, `implement-hotwire`, `optimize-performance`, `generate-api-collection`, `create-service-object`, `integrate-api-client`, `model-domain` | When the diff or task matches the skill's description |
| Rust | `async-tokio`, `rust-best-practices`, `rust-review` | Async code, Rust work, Rust reviews |
| Planning | `candor`, `idea-preplan-interrogator`, `judgment-gate`, `plan-sprint`, `generate-status-report`, `github-issue` | On request |
| Output style | `ponytail`, `i-have-adhd` | Their rules are inlined in `agents/AGENTS.md`, which says to load the full skills only when asked |
| Other | `teach`, `impeccable`, `graphify`, `rex`, `skill-comply` | `impeccable` is off in Claude (`skillOverrides`); `graphify` only on `/graphify`; `skill-comply` only on `/skill-comply <path>`, because each run makes several `claude -p` calls |

Install sources:

- `profile:<name>`: the `<repo>/<skill>` entries of that profile in `agnostic-planning-skills/profiles.json`, including the profiles it extends.
- `<repo>/<skill>`: cloned from `github.com/igmarin/<repo>` into `~/.agents/src` and linked. These clones are install-only. A dev checkout lives elsewhere, so switching branches there does not change the live skills.
- `npx:<owner/repo>@<skill>`: `npx skills add <owner/repo> -g -a codex -s <skill>`. `rust-best-practices` and `rust-review` come from `morganlinton/BeautifulRust`; `impeccable` from `pbakaus/impeccable`; `skill-comply` from `affaan-m/ECC` (that one skill, not the ECC plugin).
- `cmd:<skill> <command>`: `graphify install --platform agents` and `rex skill setup --agent codex`.

`setup.sh` never deletes a skill. An unlisted one moves to `~/.agents/skills-pruned/`, so you can move it back. It also trims `~/.agents/.skill-lock.json` to the `npx:` skills, so `npx skills update -g` does not reinstall pruned skills or write into the own-skill clones.

To add or remove an own skill, change the profile in `agnostic-planning-skills/profiles.json` and merge it. For a third-party skill, edit the `npx:` or `cmd:` lines in `agents/skills.txt`. Then run `./setup.sh --dry-run`, then `./setup.sh`.

## Claude settings: `claude/settings.json`

One file for every Claude config dir. It sets:

- `model` to `sonnet` and `advisorModel` to `opus`, plus an effort level per model in `modelSettings`; see [Model tiers](#model-tiers).
- `permissions`: `defaultMode` `auto`, all `mcp__codegraph__*` tools allowed, and deny rules for `.env*`, `~/.zsh/keys.zsh`, `~/.ssh`, `~/.aws`, force pushes and git commands that skip hooks (`--no-verify`, `git commit -n`, `-c core.hooksPath`). Ask rules prompt, even in auto mode, before a RuboCop, Standard, clippy or rustfmt config file is edited, so an agent cannot quietly loosen a check to make it pass. A `claude -p` run denies those edits. Bash rules match the command text, so they stop the usual form of a command, not every form.
- The `rubocop-hook` `PostToolUse` hook: after an edit to a Ruby file it runs RuboCop on that file and shows Claude the offenses. It does nothing in a repo without a `.rubocop.yml` and RuboCop in `Gemfile.lock`, and never autocorrects. It loads the repo's RuboCop config, so it runs that repo's code.
- The `rex` `SessionStart` hook, the enabled plugins, and `impeccable` off.
- `theme`, `worktree.baseRef` `fresh` and `autoContinueAtUsageLimit`.
- `superpowers@synced` off, a `deniedMcpServers` list of claude.ai connectors, and 5 synced skills hidden from Claude; see below.

Keys that differ per machine stay out of it: [settings-migration.md](settings-migration.md).

### Model tiers

| Tier | Model, effort | How it is used |
| --- | --- | --- |
| Top | Opus 5.6, high | `/model opus` for hard work; also the advisor that Sonnet consults |
| Regular | Sonnet 5.6, high | Default for new sessions |
| Simple | Haiku 5.5, medium | The `chore` subagent (`claude/agents/chore.md`): a standalone commit, a decided GitHub reply, `graphify update` |

The settings use the aliases `opus`, `sonnet` and `haiku`, which move to newer versions over time; `modelSettings` is keyed by full model ID, so add an entry when an alias moves. `/model` and `/advisor` save their choice into the linked `claude/settings.json`, so switching tiers there shows up in `git diff`. To switch for one session only, start it with `claude --model opus`.

One line in `agents/AGENTS.md` sends these chores to `chore`; without it, Sonnet made a test commit itself. Ask for the agent by name to force it. Commits inside `heads-down` and `ship-gate` stay in the main session: starting a subagent for each would cost more than the commit.

### What is turned off to keep session context small

Every enabled plugin and connector adds text to every session, used or not.

| Off | How | Why | Saved per session (approx.) |
| --- | --- | --- | --- |
| `superpowers` plugin (synced from the claude.ai org account, not marked required) | `"superpowers@synced": false` in `enabledPlugins` | Its `SessionStart` hook injects "invoke a skill before ANY response", which `agents/AGENTS.md` then has to override; plus 15 skill descriptions | 3.4 KB hook text + 2.9 KB skill list, about 1,600 tokens |
| `small-business` and `supabase` plugins (synced, not required) | `"<name>@synced": false` in `enabledPlugins` | Not used; `small-business` alone registers about 30 MCP entries in the personal config | not measured |
| 25 claude.ai connectors: Google (Gmail, Calendar, Drive, Docs, Sheets, Slides), Claude Docs, Claude Data, Meetings, Cloudflare, Asana, Atlassian, Box, Canva, Figma, HubSpot, Intercom, Notion, Slack, monday.com, PubMed, bioRxiv, ChEMBL, Clinical Trials, Scite | `deniedMcpServers` entries by display name (`"claude.ai Gmail"`) | Not used for coding; each adds tool names and some add server instructions | 139 tool names (about 1,600 tokens) plus server instructions (estimate: 6 KB, about 1,500 tokens) |
| 5 synced claude.ai skills: `anthropic-skills:morning`, `claude-science-migration`, `import-memory`, `google-workspace`, `docs` | `"user-invocable-only"` in `skillOverrides` (full `anthropic-skills:` name) | Not used for coding; `docs` and `google-workspace` need connectors that are denied above | 2.8 KB of descriptions, about 700 tokens. `/name` still works |

Kept: `claude.ai Linear` (tickets) and, in the personal account, Graphify, Vercel, Render, Hugging Face, hub-tracker, PayPal and Upwork. Kept synced skills: `pdf`, `docx`, `xlsx`, `pptx`, `skill-creator`, `deep-research`, and the browser and computer-use skills.

Turn one back on: delete its line from `claude/settings.json`. The change applies to all three config dirs at once, because each `settings.json` is a link to this file. `/mcp` cannot re-enable a denied connector; the denylist wins.

Claude Code labels a denied connector "blocked by enterprise policy" (and `claude -p` prints that warning on stderr every run). Here the block comes from `deniedMcpServers` in this file, not from an admin.

The `deniedMcpServers` list covers sessions where Claude Code fetches connectors itself: terminal, VS Code and JetBrains. It does not reach the desktop app's local and SSH sessions or cloud sessions; there, your claude.ai connector settings and managed settings decide ([how connectors reach Claude Code](https://code.claude.com/docs/en/mcp#how-connectors-reach-claude-code)).

Sources: [settings reference](https://code.claude.com/docs/en/settings-reference) (`enabledPlugins`, `deniedMcpServers`, `skillOverrides`), [synced plugins](https://code.claude.com/docs/en/plugins/loading#control-which-synced-plugins-load), [disable claude.ai connectors](https://code.claude.com/docs/en/mcp#disable-claude-ai-connectors).
