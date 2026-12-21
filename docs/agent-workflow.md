# Agent workflow: lean, high-signal

Status: approved; being implemented on branch `chore/lean-agent-workflow` (2026-12-20). Source: 7-agent audit of the five skill repos,
`~/.agents/skills`, three Claude configs and 200 local transcripts, plus your
interview answers.

Evidence limit: the usage counts come from this personal Mac. Your daily Rails
work runs on the work computer, so the Rails/Ruby verdicts below rest on
content (contradictions, duplicates, blocking gates), not on zero-use counts.
Zero-use counts are only used for Elixir, the addyosmani/mattpocock sets and
the TypeScript skills.

## Your answers, as constraints

- Work: 80% backend, 20% frontend (Rails/Ruby daily; Rust OSS; Elixir casual).
- Pain: over-explaining; not following best practices.
- Autonomy: everything (edit, test, lint, commit, push, PR, external calls).
- Done: tests green, lint clean, local `ocr` review run, every AC covered,
  draft PR for you to review.
- Both machines must be identical; dotfiles is the source of truth.

## Workflow Map

```
 request ──► classify (no tool call; first matching row wins)
   │
   ├─ question / explain ───────────────► answer only. STOP.
   ├─ vague idea, no ticket ────────────► idea-preplan-interrogator (on demand). STOP at verdict.
   ├─ ticket / issue / "build X" ───────► [1] intake ──► [2] heads-down ──► [4] ship-gate ──► HUMAN: review draft PR
   ├─ bug report ───────────────────────► [2] heads-down (bug mode: reproduce first) ──► [4] ship-gate ──► HUMAN
   └─ "review" / PR comments ───────────► [4] ship-gate (review mode). STOP at findings or fixes pushed.
            [3] stack baseline loads alongside [2] and [4] whenever code is touched
```

### Handoffs (each artifact is a file or the PR, never only chat)

| From → to | Artifact |
|---|---|
| intake → heads-down | `AC1..ACn` list with a proof per AC, in the PR body draft |
| heads-down → ship-gate | branch with commits; AC → test map |
| ship-gate → you | draft PR: AC table with evidence, test/lint/ocr results, skipped/risk lines |

### Stop conditions

- Done: every ship-gate check passed and the draft PR exists. Final message is
  at most 8 lines: PR link, AC table status, what was skipped, one risk.
- Blocked: same failure after 3 different fix attempts; missing credential;
  a HITL gate below. Stop with: the failing command, the assumption that is
  probably wrong, and one question.
- Out of scope found: note it in the PR under "Follow-ups"; do not build it.

### Human-in-the-loop gates (the only ones)

1. Intake: AC are ambiguous and the code cannot answer it. One batch, at most
   3 questions, each with a default you will take if no answer is given.
2. Before: production data, secrets, deploy, `gem push`/release, force push,
   history rewrite, deleting data in a migration, anything irreversible.
3. Draft PR review. The agent never merges and never marks a PR ready.

Everything else is reversible and proceeds without asking. A bare "ok/yes/go"
from you is never needed for reversible work (10.5% of your turns today are
exactly that).

## Always-on rules (not skills; not counted in the 4)

Replace the "read three SKILL.md files on turn one" ritual (about 3.7k tokens
plus 1-2 tool calls in every session and subagent) with about 1.5 KB of rules
inlined in `AGENTS.md`:

- Ponytail: smallest complete change; reuse before writing; no speculative
  abstraction; finish callers/tests; end with one line of skipped/risk.
- Output (ADHD): first line is the result or next action; numbered steps;
  restate state across turns; no preamble/recap/closer; concrete time
  estimates; at most 5 items per list.
- Candor: no praise; position + reason + strongest objection; no claim stated
  as checked unless read/run this session; change position only for a new fact.
- Autonomy: act on reversible work; gates are only the HITL list above.
- During heads-down: no progress narration; one final report.

The full skills stay installed for explicit `/ponytail ultra`, etc.

### Candor audit (your skill)

- Keep: the HARD-GATE and the Grounds table are the strongest anti-"over-claim"
  rules in the stack and directly fight "does not follow best practices"
  being reported as done.
- Fix: line 37 hands off to `idea-preplan-interrogator` and `judgment-gate`;
  neither is installed in the work/personal configs. Make the handoff
  conditional ("if installed") or drop it.
- Fix: the "Situations" row "turns on a fact you lack → name it, give a
  position per value" invites a question turn. Add: "if a tool can check it,
  check it; never ask what the code answers" (rule 1 of its own Grounds
  section; move it up).
- Overlap: "delete hedging adverbs" (i-have-adhd) vs "keep the hedge that
  carries uncertainty" (candor) already agree; the inlined version states it once.
- Size: 70 lines → about 10 lines inlined. Nothing in it fights heads-down mode.

## The 4 core skills

### 1. `intake` (planning pack; replaces requirements-clarifier, create-prd, review-prd, plan-tickets, estimate-tasks, generate-tdd-tasks)

- Trigger: a ticket/issue link or ID, pasted ticket text, or a "build X" request
  with more than one behavior. Not for questions, one-line fixes, or reviews.
- Input: ticket text (Linear/GitHub via MCP or `gh`), the repo.
- Output: `AC1..ACn` in Given/When/Then, each with its proof (spec file or
  command); assumptions with defaults; out-of-scope list. Written as the PR
  body draft (`.git/agent/<ticket-or-slug>/pr-body.md`), not as a chat essay.
- Constraints: read the code before asking anything; at most 3 questions, one
  batch, each with a default; never invent AC the ticket does not imply (put
  them under "Suggested follow-ups"); no estimates or sprint talk unless asked.
- Failure it prevents: shipping code that passes tests but misses an AC, and
  burning turns on questions the code already answers.

### 2. `heads-down` (agnostic pack; replaces work-router, code-workflow modes, triage-bug flow, rails-feature, rails-maintenance)

- Trigger: AC exist (from intake or the ticket) and you said go, "heads-down",
  or gave a ticket with clear AC. Bug mode when the input is a bug report.
- Input: AC list, repo, stack baseline (skill 3).
- Output: a branch `<type>/<ticket>-<slug>` with small commits; AC → test map.
- Loop per AC: failing test at the right boundary (bug mode: reproduce first) →
  smallest change → test green → lint changed files → commit. Then hand to
  ship-gate.
- Constraints: no questions or progress messages during the loop; only the
  HITL gates stop it; 3 different failed fixes on the same error → stop with
  the suspect assumption; never widen scope; read neighbors with codegraph →
  xerj → grep, not a mandatory "context summary" turn.
- Failure it prevents: propose-and-wait loops and long mid-task explanations
  ("over-explains"), and half-finished work that skips callers or tests.

### 3. `<stack>-baseline`: `rails-baseline` for daily work (`rust-essentials`, `elixir-essentials` fill the same slot)

- Trigger: any code change or review in a repo with a `Gemfile` (Cargo.toml →
  rust-essentials; mix.exs → elixir-essentials). Loads with skills 2 and 4.
- Input: the repo's `Gemfile.lock`, `.rubocop.yml`/`.standard.yml`, schema,
  one neighbor file per layer touched.
- Output: none of its own; it constrains the code heads-down writes.
- Content (merged from load-context, plan-tests, write-tests, test-service,
  apply-code-conventions, apply-stack-conventions, rails-feature, code-review
  (severity labels, Always-Critical list), review-architecture):
  house conventions first (the repo's config beats the card); one service
  result contract (pick `create-service-object`'s and delete the other two);
  one RSpec style (resolve `write-tests:24-25` vs `test-service:20,98`);
  spec-type boundary table (7 rows from plan-tests); frozen_string_literal;
  YARD on changed public APIs; versions checked against `Gemfile.lock`;
  pointers to the on-demand cards below. At most 180 lines; overflow in `references/*.md`. Plain Ruby / gems get
  `ruby-baseline` (at most 80 lines; replaces code-workflow).
- Constraints: no blocking checkpoints, no eval-grader text ("fails the audit",
  "simulated output", answer.md), no generic Rails the model already knows.
- Failure it prevents: "does not follow best practices", meaning the model's
  generic Rails instead of your house conventions, and three contradictory
  service/spec contracts loading at once.

### 4. `ship-gate` (agnostic pack; replaces rails-review + pack code-review as the entry; review cards become its sub-passes)

- Trigger: heads-down finished; or you say "ready", "ship it", "review this",
  or hand it PR comments.
- Input: branch, base branch, AC list.
- Output: a draft PR, or (review mode) a findings list with file:line and fixes pushed.
- Steps, in order, each must pass:
  1. Relevant tests, then the full suite if under 10 min.
  2. Lint: rubocop/standard (`-a` on changed files), plus brakeman if Rails;
     clippy/fmt for Rust; credo/format for Elixir.
  3. Diff-triggered passes: migration → review-migration; auth/params/uploads
     → security-check; jobs → implement-background-job rules.
  4. `scripts/ocr-review.sh --from origin/<base>` if present, else the shared
     `agent-review --from origin/<base>`, else `ocr review --from origin/<base>`;
     fix critical/high; at most 2 rounds; list the rest in the PR.
  5. AC table: each AC → spec/command → result. Any AC without evidence fails.
  6. Commit, push branch, `gh pr create --draft` with that body.
- Constraints: never merge, never `gh pr ready`, never force push; no review
  checklist "for appearance"; not named `code-review` (built-in collides).
- Failure it prevents: "done" claimed without evidence, a PR missing an AC,
  and the CI-polling loop (`gh run watch --exit-status` once; save failing log
  to a file once).

## On-demand cards (kept; loaded only when the diff or task matches)

Rails/Ruby: review-migration, security-check, implement-background-job,
integrate-api-client, implement-authorization, implement-hotwire (your 20%
frontend), optimize-performance, create-service-object, `rails-engine`
(merge of 8 engine cards: create, installer, extract, test, document, review,
upgrade, release; mostly for rails-ai-bridge). implement-graphql is pruned:
graphql-ruby is no longer used.
Planning: idea-preplan-interrogator (absorbs grilling), github-issue,
judgment-gate, plan-sprint (absorbs prioritize-backlog), generate-status-report
(absorbs identify-risks).
Rust: rust-essentials (absorbs error-handling, type-driven-design,
ownership-borrowing), async-tokio, rust-best-practices, rust-review.
Other: impeccable (per project), graphify (explicit only), rex, teach.

## Prune

- Rails: rails-maintenance, setup-environment, refactor-code (heads-down
  refactor mode), version-api and seed-database (their no-constantize and
  no-hardcoded-credentials rules move into security-check), implement-graphql.
  Merged into rails-baseline: rails-feature, rails-review, load-context,
  plan-tests, write-tests, test-service, code-review, review-architecture,
  apply-code-conventions, apply-stack-conventions. Merged into rails-engine:
  create-engine, create-engine-installer, extract-engine, test-engine,
  document-engine, review-engine, upgrade-engine, release-engine. Dead `hooks/` dir.
- Ruby: code-workflow (replaced by ruby-baseline), generate-tdd-tasks (intake),
  triage-bug (heads-down bug mode), write-yard-docs (rule in baseline),
  implement-calculator-pattern (into create-service-object reference),
  define-domain-language and review-domain-boundaries (into model-domain,
  which becomes on-demand).
- Planning: work-router (and `scripts/router-fixtures.json` plus router tests),
  task-complexity-classifier (and its per-task call in the dotfiles CLAUDE.md),
  create-retrospective, llm-judgment-layer, review-prd, requirements-clarifier,
  estimate-tasks, create-prd and plan-tickets (intake), prioritize-backlog
  (into plan-sprint), identify-risks (into generate-status-report).
- Rust: error-handling, type-driven-design, ownership-borrowing (into rust-essentials).
- Third-party (zero use, duplicates): ask-matt, setup-matt-pocock-skills,
  setup-ts-deep-modules, migrate-to-shoehorn, mattpocock code-review,
  code-review-and-quality, context-engineering, debugging-and-error-recovery,
  documentation-and-adrs, git-workflow-and-versioning, shipping-and-launch,
  source-driven-development, browser-testing-with-devtools,
  performance-optimization, coderabbit-config, rust-port. Keep `synced`: it is
  the Claude app's org-sync folder, and `setup.sh` never touches it.
- Elixir: install nothing until an Elixir project exists. In the repo, light
  pass only: rename code-review to elixir-review (the built-in name collides);
  merge per the audit later (low priority).
- Dead hooks: rails and elixir `hooks/hooks.json` never run (not installed as plugins).

## Install: identical on both machines (dotfiles)

1. `dotfiles/agents/AGENTS.md`: the single global instruction file, under
   4 KB (always-on rules + workflow + gates + search order + secrets).
   `setup.sh` links it to `~/.agents/AGENTS.md`, `~/.codex/AGENTS.md` and
   `CLAUDE.md` in every `~/.claude*` dir it finds. The old
   `claude/CLAUDE.md` and `codex/AGENTS.md` are removed.
2. `setup.sh` removes `~/AGENTS.md` only if it is the symlink to
   `.agents/AGENTS.md`: it made every session under `~` load the file twice.
3. `dotfiles/agents/skills.txt`: pinned list (foundation, ruby-rails and rust
   profiles + kept third-party skills; Elixir is not installed). `setup.sh`
   clones missing igmarin repos into `$SKILLS_SRC`, symlinks each skill into
   `~/.agents/skills`, installs missing third-party skills (`npx skills add`,
   `graphify install`, `rex skill setup`), moves unlisted entries to
   `~/.agents/skills-pruned/`, and links only that list into each
   `~/.claude*/skills`. `./setup.sh --dry-run` prints every action.
4. `dotfiles/claude/settings.json`: one plugin set, linked into every
   `~/.claude*` dir; account aliases stay (separate logins), content is
   identical. Machine-specific keys: `docs/settings-migration.md`.
5. `dotfiles/bin/agent-review`: shared ocr wrapper (needs `OCR_CLAUDE_SVC_TOKEN`
   in `~/.zsh/keys.zsh`); per-repo `scripts/ocr-review.sh` wins when present.
6. Context trims: `XERJ_DISABLE_FEEDBACK=true` in env (done); disconnect unused
   claude.ai connectors in the work account; remove `founder@emotix` from
   project settings; remove impeccable agents from configs that disable it;
   one-line override for serena's "CRITICAL: call initial_instructions".

## Execution order (each = branch + draft PR, never main)

1. dotfiles: AGENTS.md, settings, skills.txt, setup.sh, agent-review. About 45 min.
2. agnostic-planning-skills: intake, heads-down, ship-gate, prunes, profiles.json. About 1.5 h.
3. rails-agent-skills + ruby-core-skills: rails-baseline, rails-engine, merges, prunes. About 2-3 h.
4. rust-core-skills: fold 3 cards into rust-essentials. About 20 min.
5. Re-run `setup.sh` here, then on the work machine; verify the skill listing
   matches `skills.txt` in both.
