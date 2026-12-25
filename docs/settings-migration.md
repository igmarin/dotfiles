# Machine-specific Claude settings

`<config dir>/settings.machine.json` holds the Claude Code settings that only work on one machine; it is not in git, and the `claude` shell function loads it.

Every Claude config dir (`~/.claude`, `~/.claude-work`, `~/.claude-personal`) links `settings.json` to the shared `claude/settings.json`. A key belongs in `settings.machine.json` instead when it holds an absolute path, points at a local service, or is wanted on one machine only.

## How it loads

Claude Code has no user-level `settings.local.json` (only the project file `.claude/settings.local.json`). So the `claude` function in `.zsh/aliases.zsh` passes the file with `--settings` when it exists:

```zsh
claude() {
  local f="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.machine.json"
  if [ -f "$f" ]; then command claude --settings "$f" "$@"; else command claude "$@"; fi
}
```

- Covered: `claude`, `claude-work` and `claude-personal` started from zsh. The two aliases set `CLAUDE_CONFIG_DIR` and call this function.
- Not covered: the Claude desktop app, and `fabrikmsta-work`, which runs `fabrikmsta` instead of `claude`.
- Check: in a session, `/status` lists `Command line arguments` under `Setting sources`.
- Telemetry variables (`OTEL_*`) in an `env` block and hooks do take effect with `--settings`: on 2026-12-24, Claude Code 2.1.355 sent logs, metrics and traces to a local test listener. `terma doctor` still reports `Claude Code not exporting to the local relay` after the keys move here. Do not run the `terma setup` it suggests: that writes the keys back into the repo file.

## Keys in use

Key names only, as found on the personal Mac on 2026-12-24; values stay in the local files. Another machine may differ.

| Config dir | Keys | Source |
| --- | --- | --- |
| all three | `env` (`CLAUDE_CODE_*`, `OTEL_*`), `otelHeadersHelper`, `statusLine` | terma: local telemetry endpoint, absolute paths |
| `~/.claude-work`, `~/.claude-personal` | `hooks`: the same 8 events as `~/.claude` | terma hooks with absolute paths |
| `~/.claude` | `hooks`: `PostToolUse`, `SessionStart`, `Stop`, `StopFailure`, `SessionEnd`, `SubagentStart`, `SubagentStop`, `UserPromptSubmit` | terma, impeccable and herdr hooks with absolute paths |
| `~/.claude` | `tui` | preference for this config dir only |
| `~/.claude-work` | `autoMode.environment` | generated per machine; holds local paths |
| `~/.claude-personal` | `hooks`: `PostToolUse`, `SessionStart`, `Stop` | impeccable hooks with absolute paths |
| `~/.claude-personal` | `tui` | preference for this config dir only |

The `rex` `SessionStart` hook is portable, so it lives in `claude/settings.json`. To use a `tui` setting on every machine, move it to `claude/settings.json`.

## Setting up another machine

1. Run `./setup.sh`. It moves each real `~/.claude*/settings.json` to `settings.json.bak` and links the shared file in its place.
2. Compare each `.bak` with `claude/settings.json`. Copy the machine-only keys (see the table) into `<config dir>/settings.machine.json`. For any other key the shared file does not set, move it there only if that machine still needs it.
3. Start `claude` from a new zsh and check `/status`.

## Tools that write through the symlink

`~/.claude/settings.json` is a symlink into this repo, so a tool that edits it edits `claude/settings.json`. terma did this: it wrote its hooks, `env`, `otelHeadersHelper` and `statusLine` into the repo file, and commit `a6765c7` reverted them. It wrote them again by 2026-12-24, so expect this after `terma setup` or `terma update`. A plain `rex skill setup` (without `--agent codex`) writes its hook the same way.

After installing or updating such a tool:

1. Run `git diff claude/settings.json`.
2. Move any machine-only keys into `<config dir>/settings.machine.json`.
3. Restore the repo file with `git checkout -- claude/settings.json`.
