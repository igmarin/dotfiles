# Claude settings migration

`setup.sh` links `claude/settings.json` into `~/.claude` and every `~/.claude-*` dir.
The live file it replaces is kept as `settings.json.bak`. This table lists, per live
file on the personal Mac (2026-12-20), each key the portable file does not carry
and where it should go. Key names only; copy values from the `.bak`.

Where machine keys go: `<config dir>/settings.machine.json` (not in git). Claude Code
has no user-level `settings.local.json` (the settings docs list only the project file
`.claude/settings.local.json`), so the `claude` function in `.zsh/aliases.zsh` passes
the file with `--settings` when it exists. That covers `claude`, `claude-work` and
`claude-personal` in a shell. The desktop app and `fabrikmsta-work` do not load it.
Check with `/status`: the `Setting sources` line shows `Command line arguments`.
Unverified: whether telemetry (`OTEL_*`) vars in an `env` block apply from `--settings`;
the docs only say they are ignored from project and local files.

Do this before a real `setup.sh` run: create each `settings.machine.json` from the
rows below, then run setup and copy values from the `.bak`.

## Choices where the live files disagreed

| Key | Portable value | Other live values |
|---|---|---|
| `model` | opus (work, personal) | sonnet (`~/.claude`) |
| `modelSettings` (effort) | work set: opus high, fable high, sonnet medium, haiku high | `~/.claude`: opus xhigh; personal: all medium |
| `advisorModel` | opus (work) | fable (personal) |

## `~/.claude/settings.json`

| Key | Move to | Why |
|---|---|---|
| `description` | drop | leftover from the impeccable hook installer |
| `env` (CLAUDE_CODE_*, OTEL_*) | `~/.claude/settings.machine.json` | telemetry endpoint is machine-specific |
| `otelHeadersHelper` | `~/.claude/settings.machine.json` | absolute terma path |
| `statusLine` | `~/.claude/settings.machine.json` | terma, this machine only |
| `hooks.PostToolUse` (terma, impeccable) | `~/.claude/settings.machine.json` | absolute paths |
| `hooks.SessionStart` (herdr, terma, impeccable) | `~/.claude/settings.machine.json` | absolute paths; rex hook is already portable |
| `hooks.Stop`, `hooks.StopFailure`, `hooks.SessionEnd`, `hooks.SubagentStart`, `hooks.SubagentStop`, `hooks.UserPromptSubmit` (terma, impeccable) | `~/.claude/settings.machine.json` | absolute paths |
| `tui` | `~/.claude/settings.machine.json`, or add to the portable file if wanted on both machines | preference not in the work file |
| `enabledPlugins.beautiful-rust`, `enabledPlugins.rust-anything` | none (portable file sets false) | pruned |
| `extraKnownMarketplaces.beautiful-rust`, `extraKnownMarketplaces.rust-anything` | drop | no enabled plugin uses them |

## `~/.claude-work/settings.json`

| Key | Move to | Why |
|---|---|---|
| `autoMode.environment` | `~/.claude-work/settings.machine.json` | generated per machine; holds local paths |
| `enabledPlugins.swift-lsp`, `enabledPlugins.supabase` | drop | already false |
| `extraKnownMarketplaces.beautiful-rust`, `.rust-anything`, `.emotix` | drop | no enabled plugin uses them |

## `~/.claude-personal/settings.json`

| Key | Move to | Why |
|---|---|---|
| `hooks.PostToolUse`, `hooks.SessionStart`, `hooks.Stop` (impeccable) | `~/.claude-personal/settings.machine.json` | absolute paths; impeccable is off by default (`skillOverrides`) |
| `tui` | `~/.claude-personal/settings.machine.json`, or the portable file | preference not in the work file |
| `enabledPlugins.frontend-design`, `enabledPlugins.*@synced` | drop | already false |
| `extraKnownMarketplaces.emotix` | drop | founder is off |
