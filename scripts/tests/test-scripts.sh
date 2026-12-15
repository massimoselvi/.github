#!/usr/bin/env bash
# Edge-case tests for the two repository management scripts, run against a
# stubbed gh (Requirements 2.3, 2.6, 4.1, 4.3, 4.5):
#   update-repo-metadata.sh: keeps an existing description, continues after
#     a failing repository (read failure and edit failure), exits non-zero.
#   archive-stale-repos.sh: skips an already archived repository, continues
#     after a failure, targets exactly the six Stale_Repos.
# Usage: scripts/tests/test-scripts.sh
# Bash 3.2 compatible. No network calls: a fake gh is placed first on PATH in
# a temp directory (removed on exit) and logs every call. GH_TOKEN and
# GITHUB_TOKEN are unset, so a real gh could not authenticate anyway.
# Exit codes: 0 all pass, 1 an assertion failed, 2 setup error.

LC_ALL=C
export LC_ALL

SCRIPTS="$(cd "$(dirname "$0")/.." && pwd)"
METADATA="$SCRIPTS/update-repo-metadata.sh"
ARCHIVE="$SCRIPTS/archive-stale-repos.sh"
for f in "$METADATA" "$ARCHIVE"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: script not found: $f" >&2
    exit 2
  fi
done

unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN

TMP="$(mktemp -d)" || exit 2
trap 'rm -rf "$TMP"' EXIT INT TERM

BIN="$TMP/bin"
STATE="$TMP/state"
LOG="$TMP/gh.log"
mkdir -p "$BIN" "$STATE" || exit 2

# Fake gh. Behaviour is driven by marker files in $STUB_STATE:
#   desc-<repo>        live description of <repo> (absent: empty)
#   topics-<repo>      live topic count of <repo> (absent: 0)
#   failview-<repo>    "repo view" fails for <repo>
#   failedit-<repo>    "repo edit" fails for <repo>
#   archived-<repo>    <repo> is archived (also created by "repo archive")
#   failarchive-<repo> "repo archive" fails for <repo>
cat > "$BIN/gh" <<'STUB'
#!/bin/bash
echo "$*" >> "$STUB_LOG"
cmd="$1 $2"
repo="${3#*/}"
S="$STUB_STATE"
case "$cmd" in
  "repo view")
    if [ -e "$S/failview-$repo" ]; then
      echo "stub: cannot view $repo" >&2
      exit 1
    fi
    case "$*" in
      *isArchived*)
        if [ -e "$S/archived-$repo" ]; then echo true; else echo false; fi
        ;;
      *)
        d=""; n=0
        [ -f "$S/desc-$repo" ] && d="$(cat "$S/desc-$repo")"
        [ -f "$S/topics-$repo" ] && n="$(cat "$S/topics-$repo")"
        printf '%s\t%s\n' "$d" "$n"
        ;;
    esac
    ;;
  "repo edit")
    if [ -e "$S/failedit-$repo" ]; then
      echo "stub: cannot edit $repo" >&2
      exit 1
    fi
    ;;
  "repo archive")
    if [ -e "$S/failarchive-$repo" ]; then
      echo "stub: cannot archive $repo" >&2
      exit 1
    fi
    : > "$S/archived-$repo"
    ;;
  *)
    echo "stub: unexpected call: $*" >&2
    exit 99
    ;;
esac
exit 0
STUB
chmod +x "$BIN/gh" || exit 2

PATH="$BIN:$PATH"
export PATH
STUB_LOG="$LOG"
STUB_STATE="$STATE"
export STUB_LOG STUB_STATE

# Sanity: the stub, not a real gh, must be what the scripts will run.
if [ "$(command -v gh)" != "$BIN/gh" ]; then
  echo "ERROR: stub gh is not first on PATH" >&2
  exit 2
fi

failures=0
checks=0

pass() { checks=$((checks + 1)); echo "ok   $1"; }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); echo "FAIL $1" >&2; }

# assert_count <label> <expected> <fixed-prefix>: log lines starting with prefix
assert_count() {
  # Anchored at line start, prefix escaped for use in a basic regex.
  got="$(grep -c "^$(printf '%s' "$3" | sed 's/[.[\*^$/]/\\&/g')" "$LOG" | tr -d ' ')"
  if [ "$got" = "$2" ]; then pass "$1"; else fail "$1 (expected $2, got $got)"; fi
}

assert_status() {
  if [ "$3" = "$2" ]; then pass "$1"; else fail "$1 (expected exit $2, got $3)"; fi
}

assert_contains() {
  case "$3" in
    *"$2"*) pass "$1" ;;
    *) fail "$1 (missing '$2')" ;;
  esac
}

assert_lacks() {
  case "$3" in
    *"$2"*) fail "$1 (found '$2')" ;;
    *) pass "$1" ;;
  esac
}

reset_stub() {
  rm -f "$STATE"/* "$LOG"
  : > "$LOG"
}

# ---------------------------------------------------------------------------
# Metadata_Script
# ---------------------------------------------------------------------------
echo "== update-repo-metadata.sh"
reset_stub
# seatlock has a description but no topics; iView cannot be read;
# so-elegant cannot be edited. Everything else is empty.
printf '%s' "Hand written description" > "$STATE/desc-seatlock"
: > "$STATE/failview-iView"
: > "$STATE/failedit-so-elegant"

out="$(bash "$METADATA" 2>"$TMP/err")"; rc=$?
err="$(cat "$TMP/err")"

assert_status "metadata: exits non-zero when a repository failed" 1 "$rc"
assert_count "metadata: seatlock edited once" 1 "repo edit massimoselvi/seatlock "
edit_line="$(grep '^repo edit massimoselvi/seatlock ' "$LOG")"
assert_lacks "metadata: existing description is kept" "--description" "$edit_line"
assert_contains "metadata: topics still added for seatlock" "--add-topic" "$edit_line"
assert_count "metadata: unreadable repo is not edited" 0 "repo edit massimoselvi/iView "
assert_contains "metadata: failed read is reported on stderr" "WARN: iView" "$err"
assert_contains "metadata: failed edit is reported on stderr" "WARN: so-elegant" "$err"
# Repositories after the failures in repo-metadata.tsv are still processed.
assert_count "metadata: continues after failure (iView-first)" 1 "repo edit massimoselvi/iView-first "
assert_count "metadata: continues after failure (TravisCI-test)" 1 "repo edit massimoselvi/TravisCI-test "
assert_contains "metadata: successful repo reported OK" "OK: TravisCI-test updated" "$out"

# A repository that has both description and topics is left alone.
reset_stub
printf '%s' "Hand written description" > "$STATE/desc-seatlock"
printf '%s' "3" > "$STATE/topics-seatlock"
out="$(bash "$METADATA" 2>/dev/null)"; rc=$?
assert_status "metadata: exits 0 when nothing fails" 0 "$rc"
assert_count "metadata: complete repo is not edited" 0 "repo edit massimoselvi/seatlock "
assert_contains "metadata: complete repo reported SKIP" "SKIP: seatlock" "$out"

# ---------------------------------------------------------------------------
# Archive_Script
# ---------------------------------------------------------------------------
echo "== archive-stale-repos.sh"
reset_stub
: > "$STATE/archived-zeit-hello-world"
: > "$STATE/failview-ImmutableModel"
: > "$STATE/failarchive-laravel-passport"

out="$(bash "$ARCHIVE" 2>"$TMP/err")"; rc=$?
err="$(cat "$TMP/err")"

assert_status "archive: exits non-zero when a repository failed" 1 "$rc"
assert_count "archive: archived repo is not archived again" 0 "repo archive massimoselvi/zeit-hello-world "
assert_contains "archive: archived repo reported SKIP" "SKIP: zeit-hello-world" "$out"
assert_count "archive: unreadable repo is not archived" 0 "repo archive massimoselvi/ImmutableModel "
assert_contains "archive: failed read is reported on stderr" "ERROR: ImmutableModel" "$err"
assert_count "archive: failed archive was attempted" 1 "repo archive massimoselvi/laravel-passport "
assert_contains "archive: failed archive is reported on stderr" "ERROR: laravel-passport: archive failed" "$err"
# Repositories after the failures are still archived.
assert_count "archive: continues after failure (laravel-passport-consumer)" 1 "repo archive massimoselvi/laravel-passport-consumer "
assert_count "archive: continues after failure (lerna-monorepo-starter-kit)" 1 "repo archive massimoselvi/lerna-monorepo-starter-kit "
assert_count "archive: continues after failure (multi-auth-laravel)" 1 "repo archive massimoselvi/multi-auth-laravel "

# Exactly six repositories are targeted: every one is read once, and with
# none archived every one is archived once. Nothing else is touched.
reset_stub
out="$(bash "$ARCHIVE" 2>/dev/null)"; rc=$?
assert_status "archive: exits 0 when nothing fails" 0 "$rc"
assert_count "archive: six archive calls" 6 "repo archive "
targets="$(grep '^repo archive ' "$LOG" | sed 's/^repo archive //; s/ --yes$//' | sort -u | wc -l | tr -d ' ')"
if [ "$targets" = "6" ]; then pass "archive: six distinct repositories"; else fail "archive: six distinct repositories (got $targets)"; fi
others="$(grep -v -c -E '^repo (view|archive) massimoselvi/(zeit-hello-world|ImmutableModel|laravel-passport|laravel-passport-consumer|lerna-monorepo-starter-kit|multi-auth-laravel)( |$)' "$LOG" | tr -d ' ')"
if [ "$others" = "0" ]; then pass "archive: no other repository is touched"; else fail "archive: no other repository is touched ($others stray call(s))"; fi

# Dry run makes no archive call.
reset_stub
out="$(bash "$ARCHIVE" --dry-run 2>/dev/null)"; rc=$?
assert_status "archive: --dry-run exits 0" 0 "$rc"
assert_count "archive: --dry-run makes no archive call" 0 "repo archive "

if [ "$failures" -gt 0 ]; then
  echo "FAIL: $failures of $checks check(s) failed" >&2
  exit 1
fi
echo "OK: $checks checks passed for update-repo-metadata.sh and archive-stale-repos.sh"
exit 0
