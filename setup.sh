#!/usr/bin/env bash
# Dotfiles bootstrap. Idempotent; backs up what it replaces (*.bak) and never
# deletes skills (unlisted ones move to ~/.agents/skills-pruned/).
#   ./setup.sh            apply
#   ./setup.sh --dry-run  print every action, change nothing
# Env: SKILLS_SRC (default ~/.agents/src) holds install-only clones of the igmarin
# skill repos, fast-forwarded to origin's default branch on every run. Keep dev
# checkouts elsewhere: a branch switch there must not change live skills.
# Written for macOS /bin/bash 3.2: no mapfile, no associative arrays.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSH_DIR="$HOME/.zsh"
AGENTS_DIR="$HOME/.agents"
SKILLS_DIR="$AGENTS_DIR/skills"
PRUNED_DIR="$AGENTS_DIR/skills-pruned"
SKILLS_SRC="${SKILLS_SRC:-$AGENTS_DIR/src}"
# Never pruned or replaced: the Claude app's org-sync folder.
KEEP="|synced|"
SKILLS_LIST="$DOTFILES_DIR/agents/skills.txt"
STAMP="$(date +%Y%m%d%H%M%S)"

DRY_RUN=0
case "${1:-}" in
  --dry-run | -n) DRY_RUN=1 ;;
  "") ;;
  *) echo "usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

# Every change goes through run, so --dry-run covers all of them.
run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf 'would:'; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}
note() { printf '%s\n' "$*"; }
exists() { [ -e "$1" ] || [ -L "$1" ]; }

# Free path: $1 itself, or $1.<timestamp> when $1 is taken.
free_path() { if exists "$1"; then printf '%s.%s' "$1" "$STAMP"; else printf '%s' "$1"; fi; }

backup() { run mv "$1" "$(free_path "$1.bak")"; }

MADE="|"  # dirs already created (or announced in a dry run)
ensure_dir() {
  if [ -d "$1" ]; then return 0; fi
  case "$MADE" in *"|$1|"*) return 0 ;; esac
  MADE="$MADE$1|"
  run mkdir -p "$1"
}

# link SRC DEST: DEST becomes a symlink to SRC. A real file or dir at DEST is backed up first.
link() {
  local src="$1" dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then return 0; fi
  ensure_dir "$(dirname "$dest")"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then backup "$dest"; fi
  run ln -sfn "$src" "$dest"
}

# copy SRC DEST: copy only when content differs; back up the old DEST.
copy() {
  if [ -f "$2" ] && cmp -s "$1" "$2"; then return 0; fi
  if [ -e "$2" ]; then backup "$2"; fi
  run cp "$1" "$2"
}

# prune PATH [NAME]: move PATH into skills-pruned/ as NAME (default: its basename).
prune() {
  ensure_dir "$PRUNED_DIR"
  run mv "$1" "$(free_path "$PRUNED_DIR/${2:-$(basename "$1")}")"
}

# ~/.claude plus every ~/.claude-* config dir (one with .claude.json or settings.json,
# so a ~/.claude-backup or cache dir is not touched).
claude_dirs() {
  printf '%s\n' "$HOME/.claude"
  local d
  for d in "$HOME"/.claude-*; do
    [ -d "$d" ] && [ ! -L "$d" ] || continue
    if exists "$d/.claude.json" || exists "$d/settings.json"; then printf '%s\n' "$d"; fi
  done
}

[ "$DRY_RUN" = 1 ] && note "DRY RUN: nothing will change."

note "== shell"
ensure_dir "$ZSH_DIR"
for f in "$DOTFILES_DIR"/.zsh/*; do copy "$f" "$ZSH_DIR/$(basename "$f")"; done
copy "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
if [ ! -f "$ZSH_DIR/keys.zsh" ]; then
  run cp "$DOTFILES_DIR/.zsh/keys.zsh.template" "$ZSH_DIR/keys.zsh"
  note "Edit $ZSH_DIR/keys.zsh with your real keys."
fi
if [ ! -f "$ZSH_DIR/local.zsh" ]; then
  run cp "$DOTFILES_DIR/.zsh/local.zsh.template" "$ZSH_DIR/local.zsh"
  note "Edit $ZSH_DIR/local.zsh for machine-specific aliases."
fi

note "== agent instructions and settings"
# These files are linked into ~, so tools (terma, a plain `rex skill setup`) that edit
# ~/.claude*/settings.json write into the repo. Warn only; never revert.
drift="$(git -C "$DOTFILES_DIR" status --porcelain -- claude/settings.json claude/agents agents/AGENTS.md .vimrc 2>/dev/null || true)"
if [ -n "$drift" ]; then
  note "WARNING: linked files have uncommitted changes (a tool may have written through the link):"
  printf '%s\n' "$drift"
  note "  Review: git -C $DOTFILES_DIR diff"
  note "  Move machine-only keys to <config dir>/settings.machine.json (docs/settings-migration.md)."
fi
AGENTS_MD="$DOTFILES_DIR/agents/AGENTS.md"
link "$AGENTS_MD" "$AGENTS_DIR/AGENTS.md"
link "$AGENTS_MD" "$HOME/.codex/AGENTS.md"
while IFS= read -r d; do
  link "$AGENTS_MD" "$d/CLAUDE.md"
  link "$DOTFILES_DIR/claude/settings.json" "$d/settings.json"
  for f in "$DOTFILES_DIR"/claude/agents/*.md; do link "$f" "$d/agents/$(basename "$f")"; done
done < <(claude_dirs)
# ~/AGENTS.md made every session under ~ load the global file twice.
if [ -L "$HOME/AGENTS.md" ]; then
  case "$(readlink "$HOME/AGENTS.md")" in
    .agents/AGENTS.md | "$AGENTS_DIR/AGENTS.md") run rm "$HOME/AGENTS.md" ;;
  esac
fi

note "== skills (from $SKILLS_LIST)"
LISTED="|"     # every skill name in skills.txt
NPX="|"        # skills.txt npx: skills (the only ones the npx lock should track)
AVAILABLE="|"  # skills present (or that would be) in ~/.agents/skills
CLONED="|"
MISSING=0      # listed own skills whose source is missing, plus unresolved profiles
ensure_dir "$SKILLS_DIR"
# An old install may point ~/.agents/skills/<name> at a real dir inside a ~/.claude* dir.
# Move that dir here first, or pruning ~/.claude*/skills below would leave the link dangling.
for e in "$SKILLS_DIR"/*; do
  [ -L "$e" ] || continue
  t="$(cd "$(dirname "$e")" && cd "$(dirname "$(readlink "$e")")" 2>/dev/null && pwd -P)/$(basename "$(readlink "$e")")" || continue
  case "$t" in
    "$HOME"/.claude*/skills/*) if [ -d "$t" ] && [ ! -L "$t" ]; then run rm "$e"; run mv "$t" "$e"; fi ;;
  esac
done

# sync_repo REPO: clone github.com/igmarin/REPO into $SKILLS_SRC, or fast-forward it. Once per run.
sync_repo() {
  local repo="$1" repo_dir="$SKILLS_SRC/$1"
  case "$CLONED" in *"|$repo|"*) return 0 ;; esac
  CLONED="$CLONED$repo|"
  if [ ! -d "$repo_dir" ]; then
    ensure_dir "$SKILLS_SRC"
    run git clone -q "https://github.com/igmarin/$repo.git" "$repo_dir" < /dev/null ||
      note "clone failed: $repo (continuing)"
  else
    run git -C "$repo_dir" pull -q --ff-only < /dev/null ||
      note "update failed: $repo (continuing)"
  fi
}

# own_skill REPO SKILL: link $SKILLS_SRC/REPO/skills/SKILL into ~/.agents/skills.
own_skill() {
  local repo="$1" skill="$2" repo_dir="$SKILLS_SRC/$1" src dest
  LISTED="$LISTED$skill|"
  sync_repo "$repo"
  src="$repo_dir/skills/$skill"
  # In a dry run an uncloned repo cannot be checked; otherwise a missing src is skipped.
  if [ ! -d "$src" ] && { [ "$DRY_RUN" = 0 ] || [ -d "$repo_dir" ]; }; then
    note "skip $skill: $src missing (branch not merged yet?)"
    MISSING=$((MISSING + 1))
    return 0
  fi
  dest="$SKILLS_DIR/$skill"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    prune "$dest"  # e.g. an old npx copy of an own skill
    run ln -sfn "$src" "$dest"
  else
    link "$src" "$dest"
  fi
  AVAILABLE="$AVAILABLE$skill|"
}

# profile_skills NAME FILE: print <repo>/<skill> for profile NAME of profiles.json FILE,
# parents ("extends") first, each skill once. perl + JSON::PP ship with macOS.
# Fails on an empty result: zero listed own skills would prune every own skill.
profile_skills() {
  perl -MJSON::PP -0777 -ne 'BEGIN { $want = shift }
    sub walk {
      my $n = shift; my $p = $P->{$n} or die "unknown profile: $n\n";
      die "extends cycle at $n\n" if $stack{$n}; local $stack{$n} = 1;
      my $x = $p->{extends}; walk($_) for ref $x ? @$x : defined $x ? ($x) : ();
      my $r = $p->{repositories} || {};
      for my $repo (sort keys %$r) {
        ref $r->{$repo} eq "ARRAY" or die "profile $n: repositories.$repo is not a list\n";
        print "$repo/$_\n" for grep { !$out{"$repo/$_"}++ } @{ $r->{$repo} };
      }
    }
    $P = decode_json($_)->{profiles} || {}; walk($want);
    %out or die "profile $want lists no skills\n"' "$1" "$2"
}

# fd 3, so installers that read stdin cannot eat the list.
while IFS= read -r line <&3 || [ -n "$line" ]; do
  line="${line%%#*}"
  line="$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [ -n "$line" ] || continue
  case "$line" in
    npx:*)
      spec="${line#npx:}"; source_repo="${spec%@*}"; skill="${spec##*@}"
      LISTED="$LISTED$skill|"
      NPX="$NPX$skill|"
      if ! [ -e "$SKILLS_DIR/$skill" ]; then
        # -a codex: install into the shared ~/.agents/skills only; claude dirs are linked below.
        run npx -y skills add "$source_repo" -g -a codex -s "$skill" -y < /dev/null ||
          note "install failed: $skill (continuing)"
      fi
      AVAILABLE="$AVAILABLE$skill|"
      ;;
    cmd:*)
      spec="${line#cmd:}"; skill="${spec%% *}"; cmd="${spec#* }"
      LISTED="$LISTED$skill|"
      if ! [ -e "$SKILLS_DIR/$skill" ]; then
        run bash -c "$cmd" < /dev/null || note "install failed: $skill (continuing)"
      fi
      AVAILABLE="$AVAILABLE$skill|"
      ;;
    profile:*)
      # Own skills from a profile in agnostic-planning-skills/profiles.json.
      profile="${line#profile:}"
      profiles_json="$SKILLS_SRC/agnostic-planning-skills/profiles.json"
      sync_repo agnostic-planning-skills
      if [ ! -f "$profiles_json" ]; then
        # Its skills are unknown, so nothing may be pruned (MISSING).
        if [ "$DRY_RUN" = 1 ]; then
          note "would resolve profile $profile from $profiles_json after the clone"
        else
          note "skip profile $profile: $profiles_json missing"
        fi
        MISSING=$((MISSING + 1))
        continue
      fi
      specs="$(profile_skills "$profile" "$profiles_json")" || {
        note "skip profile $profile: cannot resolve it from $profiles_json"
        MISSING=$((MISSING + 1))
        continue
      }
      for spec in $specs; do own_skill "${spec%%/*}" "${spec#*/}"; done
      ;;
    */*) own_skill "${line%%/*}" "${line#*/}" ;;
    *) note "skip unknown line: $line" ;;
  esac
done 3< "$SKILLS_LIST"

# graphify's description claims "any question about a codebase"; AGENTS.md says /graphify only.
# Its installer rewrites the file, so re-apply on every run.
g="$SKILLS_DIR/graphify/SKILL.md"
if [ -f "$g" ] && ! grep -q '^disable-model-invocation:' "$g"; then
  run perl -0pi -e 's/\A---\n/---\ndisable-model-invocation: true\n/' "$g"
fi

# Pruning while listed skills are missing would leave the old skills gone and the
# new ones absent (skill repos still on main). Prune only once all are present.
PRUNE=1
if [ "$MISSING" -gt 0 ]; then
  PRUNE=0
  note "$MISSING listed skill(s) or profile(s) missing: not pruning old skills. Merge or check out the skill branches, then rerun."
fi

if [ "$PRUNE" = 1 ]; then
  for e in "$SKILLS_DIR"/*; do
    exists "$e" || continue
    case "$LISTED$KEEP" in *"|$(basename "$e")|"*) continue ;; esac
    prune "$e"
  done
fi

# The npx lock must track only the npx: skills. Otherwise `npx skills update -g`
# reinstalls pruned skills or writes through own-skill symlinks into the clones.
# perl + JSON::PP ship with macOS; jq and python3 may not.
LOCK="$AGENTS_DIR/.skill-lock.json"
if [ "$PRUNE" = 1 ] && [ -f "$LOCK" ]; then
  stale="$(perl -MJSON::PP -0777 -ne 'BEGIN { $k = shift } $s = decode_json($_)->{skills} || {};
    print join(" ", grep { index($k, "|$_|") < 0 } sort keys %$s)' "$NPX" "$LOCK" 2>/dev/null)" ||
    { note "npx lock unreadable, left alone: $LOCK"; stale=""; }
  if [ -n "$stale" ]; then
    note "npx lock: dropping $(printf '%s\n' $stale | wc -l | tr -d ' ') entries not listed as npx: skills"
    run cp "$LOCK" "$(free_path "$LOCK.bak")"
    run perl -MJSON::PP -0777 -i -pe 'BEGIN { $k = shift }
      $j = JSON::PP->new->utf8->canonical->indent->indent_length(2)->space_after;
      $d = $j->decode($_); $s = $d->{skills};
      delete @{$s}{ grep { index($k, "|$_|") < 0 } keys %$s }; $_ = $j->encode($d)' "$NPX" "$LOCK"
  fi
fi

while IFS= read -r d; do
  sd="$d/skills"
  ensure_dir "$sd"
  for e in "$sd"/*; do
    exists "$e" || continue
    name="$(basename "$e")"
    case "$KEEP" in *"|$name|"*) continue ;; esac
    if [ ! -L "$e" ]; then
      # A real copy (old install) makes config dirs differ: move it out, link below.
      cfg="$(basename "$d")"
      if [ "$PRUNE" = 1 ]; then prune "$e" "${cfg#.}-$name"; else note "left alone (real dir): $e"; fi
      continue
    fi
    case "$LISTED" in *"|$name|"*) continue ;; esac
    if [ "$PRUNE" = 1 ]; then run rm "$e"; fi
  done
  IFS='|' read -r -a names <<< "${AVAILABLE#|}"
  for name in ${names[@]+"${names[@]}"}; do
    [ -n "$name" ] || continue
    dest="$sd/$name"
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
      # Dry run: the prune above was only printed, so print the link it frees up.
      if [ "$DRY_RUN" = 1 ] && [ "$PRUNE" = 1 ]; then run ln -sfn "$SKILLS_DIR/$name" "$dest"; else note "left alone (real dir): $dest"; fi
      continue
    fi
    if [ "$DRY_RUN" = 0 ] && ! [ -e "$SKILLS_DIR/$name" ]; then
      note "skip link $dest: $SKILLS_DIR/$name not installed"
      continue
    fi
    link "$SKILLS_DIR/$name" "$dest"
  done
done < <(claude_dirs)

note "== vim"
# Linked, not copied: edits made in vim land in the repo. ~/.vim/undo and
# ~/.viminfo are history (they can hold secrets) and stay out of git.
link "$DOTFILES_DIR/.vimrc" "$HOME/.vimrc"
ensure_dir "$HOME/.vim/undo"
PLUG="$HOME/.vim/autoload/plug.vim"
VIM_PLUG_TAG="0.15.0"
if command -v vim >/dev/null 2>&1; then
  if [ ! -f "$PLUG" ]; then
    run curl -fsSLo "$PLUG" --create-dirs "https://raw.githubusercontent.com/junegunn/vim-plug/$VIM_PLUG_TAG/plug.vim" ||
      note "vim-plug download failed (continuing)"
  fi
  # Installs only plugins that are missing; installed ones are not updated.
  if [ -f "$PLUG" ] || [ "$DRY_RUN" = 1 ]; then
    run vim -es -u "$HOME/.vimrc" -i NONE -c 'PlugInstall --sync' -c 'qa' < /dev/null ||
      note "PlugInstall failed (continuing): run :PlugInstall in vim"
  fi
else
  note "vim not found: skipped vim-plug"
fi

note "== bin"
link "$DOTFILES_DIR/bin/agent-review" "$HOME/.local/bin/agent-review"
link "$DOTFILES_DIR/bin/rubocop-hook" "$HOME/.local/bin/rubocop-hook"

if [ "$DRY_RUN" = 1 ]; then note "Dry run done."; else note "Done. Run: exec zsh"; fi
