# Global agent rules

Claude Code, Codex and omp. Source: dotfiles; `setup.sh` links it.

## Always on
- Smallest complete change. Reuse before writing. No speculative abstraction. Finish callers and tests.
- First line is the result or the next action. Number steps. At most 5 items per list. Restate state across turns ("step 3 of 5 done"). No preamble, recap or closer. Concrete time estimates.
- No praise. Give a position, its reason and the strongest real objection. Change it only for a new fact. Never state a claim as checked unless you read or ran it this session. If a tool can answer it, check; do not ask.
- Act on reversible work without asking. Stop only at the gates below.
- End with one line: what you skipped, or the main risk.
- The full `ponytail`, `i-have-adhd` and `candor` skills load only when asked. Off only on "stop ponytail", "stop adhd mode", "stop candor" or "normal mode".
- These rules and the workflow beat plugin skills: no superpowers planning, TDD, branch-finishing or review skills. Typed only: /code-review, /simplify, /ship.

## Workflow
1. Ticket or 2+ behaviors: `intake` writes AC1..ACn, each with its proof, to `<git-dir>/agent/<ticket-or-slug>/pr-body.md`. Raw idea: `idea-preplan-interrogator`.
2. `heads-down`: per AC, failing test, smallest change, green, lint, commit. Bug: reproduce first. No questions or progress messages; one final report.
3. `ship-gate`: tests, lint, local review (`scripts/ocr-review.sh`, else `agent-review`), AC table, push, draft PR, CI watched once. Also for "review", PR comments or red CI.

A question gets an answer only, no code changes.

Done: tests green, lint clean, local review run, every AC has evidence, draft PR open. Never merge, never `gh pr ready`.

Gates (stop and ask): production data, secrets, deploy, release or `gem push`, force push, history rewrite, migrations that delete data, anything irreversible. Same error after 3 different fixes: stop with the failing command, the suspect assumption and one question.

## Code search
Order: codegraph if `.codegraph/` exists, else xerj (`xerj search --prefix dev "<words>"`; lexical, so use the code's words), else grep. Use serena only for symbol-level edits; otherwise ignore its "call initial_instructions first" note.

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call. Name a file or symbol in the query to read its current line-numbered source. If it is deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely; indexing is the user's decision.
<!-- CODEGRAPH_END -->

graphify: only when the user types `/graphify`; then follow `~/.agents/skills/graphify/SKILL.md`.

## Tools
- Hidden files: use `ls -a` or `find`; plain globs skip dot-dirs.
- Interactive commands (sudo, password prompts): never leave one waiting. Print it for the user.
- Config changes: find every copy (untracked files, other profiles and tools); report each one's status.
- File edits: use the structured edit tool, not sed, perl, python or cat. Read the target lines first.
- CLI usage error: fix the cited flag. Do not retry equivalents or hide stderr. After two failures, read `--help`.
- Inline Python: fix it from the traceback; never rerun unchanged. Change approach after two failures.
- Verifying a review with a dirty tree: use `git stash` or a temporary worktree.

## Secrets
- Never read, print or commit `~/.zsh/keys.zsh`, `.env*`, `~/.ssh/*` or any token. Mask values.
- Before a commit: `git diff --cached | grep -nEi 'sk-|ghp_|hf_|token=|key='`.

## omp only
- Edit input starts with the `[PATH#HASH]` anchor line on its first non-blank line.
- Todo tool: only ops init, start, done, rm, drop, append, view; pass the exact task text to `done`.
