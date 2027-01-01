#!/usr/bin/env bash
# Tests for the shell scripts that cc-config runs in other projects. Run: bash tests/test.sh
set -uo pipefail

plugin="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/plugins/cc-config"
pull_hook="$plugin/hooks/auto-git-pull.sh"
staleness_hook="$plugin/hooks/check-optimize-staleness.sh"
sync_script="$plugin/skills/bootstrapping-config/scripts/sync-config-table.sh"

# Keep the developer's own git config, environment and time zone out of the results.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 TZ=UTC
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
unset CC_CONFIG_AUTO_GIT_PULL CLAUDE_PROJECT_DIR

fail=0
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export XDG_CONFIG_HOME="$work" # git reads git/ignore from here even without a global config

# The sync script formats with Prettier if it finds one. A failing stub makes the result the
# same on every machine.
mkdir "$work/bin"
printf '#!/bin/sh\nexit 1\n' > "$work/bin/prettier"
chmod +x "$work/bin/prettier"
export PATH="$work/bin:$PATH"

assert_eq() {
  if [[ "$2" != "$3" ]]; then echo "FAIL: $1 -- expected '$2', got '$3'"; fail=1; else echo "ok: $1"; fi
}

assert_contains() {
  if [[ "$3" != *"$2"* ]]; then echo "FAIL: $1 -- expected '$2' in '$3'"; fail=1; else echo "ok: $1"; fi
}

new_repo() {
  repo="$(mktemp -d "$work/repo.XXXXXX")"
  git -C "$repo" init -q -b main
}

commit() { # repo, message
  git -C "$1" commit -q --allow-empty -m "$2"
}

assert_success() { # name, exit code; prints only failures, because it runs after every script call
  if [[ "$2" != 0 ]]; then echo "FAIL: $1 exited with $2"; fail=1; fi
}

run_hook() { # hook, run directly as in hooks.json; sets $output and $context, the text for Claude
  output="$(jq -n --arg cwd "$repo" '{cwd: $cwd}' | "$1" 2>/dev/null)"
  assert_success "${1##*/}" $?
  context="$(jq -r '.hookSpecificOutput.additionalContext' <<< "$output")"
}

assert_silent() { # name; the last hook run printed nothing
  assert_eq "$1" "" "$output"
}

echo "# auto-git-pull.sh"

head_of() { git -C "$repo" rev-parse "${1:-HEAD}"; }

new_clone() { # a clone in $repo that is one commit behind its remote
  new_repo
  origin="$repo"
  echo one > "$origin/file.txt"
  echo .claude/settings.local.json > "$origin/.gitignore"
  git -C "$origin" add .
  commit "$origin" first
  repo="$(mktemp -d "$work/clone.XXXXXX")"
  git clone -q "$origin" "$repo"
  echo two > "$origin/file.txt"
  git -C "$origin" commit -q -am second
  before="$(head_of)"
  remote_head="$(git -C "$origin" rev-parse HEAD)"
}

new_clone
run_hook "$pull_hook"
assert_silent "without the opt-in the hook is silent"
assert_eq "without the opt-in nothing is pulled" "$before" "$(head_of)"
assert_eq "without the opt-in nothing is fetched" "$before" "$(head_of origin/main)"

new_clone
mkdir "$repo/.claude"
echo '{"env": {"CC_CONFIG_AUTO_GIT_PULL": "true"}}' > "$repo/.claude/settings.local.json"
run_hook "$pull_hook"
assert_eq "the opt-in in settings.local.json is enough" "$remote_head" "$(head_of)"

export CC_CONFIG_AUTO_GIT_PULL=true

new_clone
run_hook "$pull_hook"
assert_eq "a branch that is only behind is fast-forwarded" "$remote_head" "$(head_of)"
assert_contains "the fast-forward is reported" "fast-forwarded main by 1 commit(s)" "$context"
run_hook "$pull_hook"
assert_silent "an up-to-date branch is silent"

# The change is in a file the pull doesn't touch, so git alone would allow the fast-forward.
new_clone
echo mine > "$repo/.gitignore"
run_hook "$pull_hook"
assert_eq "a dirty working tree is not pulled" "$before" "$(head_of)"
assert_eq "uncommitted changes are kept" "mine" "$(cat "$repo/.gitignore")"
assert_contains "the dirty working tree is reported" "uncommitted changes" "$context"

new_clone
commit "$repo" local
before="$(head_of)"
run_hook "$pull_hook"
assert_eq "a diverged branch is neither merged nor rebased" "$before" "$(head_of)"
assert_eq "a diverged branch leaves the working tree clean" "" "$(git -C "$repo" status --porcelain)"
assert_contains "the diverged branch is reported" "diverged from origin/main (1 ahead, 1 behind)" "$context"

new_clone
git -C "$repo" checkout -q --detach
run_hook "$pull_hook"
assert_silent "a detached HEAD is silent"
assert_eq "a detached HEAD stays where it is" "$before" "$(head_of)"

new_clone
git -C "$repo" branch -q --unset-upstream
run_hook "$pull_hook"
assert_silent "a branch without an upstream is silent"
assert_eq "a branch without an upstream stays where it is" "$before" "$(head_of)"

new_clone
git -C "$repo" remote set-url origin "$work/missing"
run_hook "$pull_hook"
assert_silent "an unreachable remote is silent"
assert_eq "an unreachable remote changes nothing" "$before" "$(head_of)"

unset CC_CONFIG_AUTO_GIT_PULL

echo "# sync-config-table.sh"

marker='<!-- cc-config: last-optimize-run: 2026-08-25 abcdef1 -->'

new_project() { # CLAUDE.md on stdin
  new_repo
  mkdir "$repo/scripts"
  cp "$sync_script" "$repo/scripts/"
  echo '{}' > "$repo/settings.json"
  cat > "$repo/CLAUDE.md"
}

sync() { # sets $output
  output="$(cd "$repo" && bash scripts/sync-config-table.sh)"
  assert_success sync-config-table.sh $?
}

expected="# Test

## Key Config Files

| File | Purpose |
|------|---------|
| \`CLAUDE.md\` | Project instructions |
| \`scripts/sync-config-table.sh\` | Keeps the table in sync |
| \`settings.json\` | Some config |

## Commands

Run it."

# Columns are padded, as Prettier leaves them.
padded="# Test

## Key Config Files

| File                           | Purpose                 |
| ------------------------------ | ----------------------- |
| \`CLAUDE.md\`                    | Project instructions    |
| \`scripts/sync-config-table.sh\` | Keeps the table in sync |
| \`settings.json\`                | Some config             |

## Commands

Run it."

new_project <<< "$padded"
sync
assert_eq "existing descriptions are kept" "$expected" "$(cat "$repo/CLAUDE.md")"
sync
assert_eq "a second run reports no changes" "sync-config-table: no changes" "$output"
assert_eq "a second run changes nothing" "$expected" "$(cat "$repo/CLAUDE.md")"

# https://github.com/clever-cc-plugins/cc-config/issues/4
new_project < <(sed $'s/$/\r/' <<< "$padded")
sync
assert_eq "a CRLF checkout gets no duplicate table" "$expected" "$(tr -d '\r' < "$repo/CLAUDE.md")"
sync
assert_eq "a second run on a CRLF checkout reports no changes" "sync-config-table: no changes" "$output"

# https://github.com/clever-cc-plugins/cc-config/issues/7
with_marker="${expected/$'\n\n## Commands'/$'\n\n'$marker$'\n\n## Commands'}"

new_project <<< "$with_marker"
sync
assert_eq "a marker after the table adds no row" "$with_marker" "$(cat "$repo/CLAUDE.md")"

new_project <<< "${expected/$'\n\n| File'/$'\n\n'$marker$'\n\n| File'}"
sync
assert_eq "a marker before the table adds no row" "$with_marker" "$(cat "$repo/CLAUDE.md")"

new_project <<< "${with_marker/$'\n\n## Commands'/$'\n\n| `settings.json` | Some config |\n\n## Commands'}"
sync
assert_eq "a stray row after the marker is removed" "$with_marker" "$(cat "$repo/CLAUDE.md")"
sync
assert_eq "a second run next to the marker reports no changes" "sync-config-table: no changes" "$output"

# The repository's own copy may differ only in its header comment.
body() { sed -n '2p; /^# - Removes rows/,$p' "$1"; }
assert_eq "the repository's own copy matches the plugin's" "$(body "$sync_script")" "$(body "$plugin/../../scripts/sync-config-table.sh")"

echo "# check-optimize-staleness.sh"

days_ago() { jq -rn --argjson days "$1" 'now - $days * 86400 | strftime("%Y-%m-%d")'; }

mark() { # days since the last audit
  echo "<!-- cc-config: last-optimize-run: $(days_ago "$1") $(git -C "$repo" rev-parse HEAD) -->" > "$repo/CLAUDE.md"
}

new_repo
commit "$repo" first
run_hook "$staleness_hook"
assert_silent "a project without CLAUDE.md is silent"
echo "# Test" > "$repo/CLAUDE.md"
run_hook "$staleness_hook"
assert_silent "a project that doesn't use cc-config is silent"

mkdir "$repo/scripts"
cp "$sync_script" "$repo/scripts/"
run_hook "$staleness_hook"
assert_contains "a project that was never audited gets a reminder" "no record of" "$context"

new_repo
commit "$repo" first
mark 0
for i in {1..19}; do commit "$repo" "$i"; done
run_hook "$staleness_hook"
assert_silent "19 commits since the last audit are silent"
commit "$repo" 20
run_hook "$staleness_hook"
assert_contains "20 commits since the last audit trigger the reminder" "20 commits have landed" "$context"

new_repo
commit "$repo" first
mark 13
commit "$repo" second
run_hook "$staleness_hook"
assert_silent "13 days since the last audit are silent"
mark 14
run_hook "$staleness_hook"
assert_contains "14 days since the last audit trigger the reminder" "been 14 days" "$context"

new_repo
GIT_COMMITTER_DATE="$(days_ago 40)T12:00:00Z" commit "$repo" first
mark 30
run_hook "$staleness_hook"
assert_silent "30 days without a new commit are silent"

exit $fail
