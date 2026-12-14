#!/usr/bin/env bash
# Archive the stale public repositories. Already archived ones are skipped.
# Compatible with Bash 3.2.
# Usage: scripts/archive-stale-repos.sh [--dry-run]
# Reads live state with gh (read-only); --dry-run makes no change.
# OK, SKIP and DRY-RUN lines go to stdout; ERROR lines go to stderr.

OWNER="massimoselvi"
REPOS=(
  zeit-hello-world
  ImmutableModel
  laravel-passport
  laravel-passport-consumer
  lerna-monorepo-starter-kit
  multi-auth-laravel
)

DRY_RUN=0
case "${1:-}" in
  --dry-run) DRY_RUN=1 ;;
  "") ;;
  *) echo "Usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

failed=0
ERRF="$(mktemp)"
trap 'rm -f "$ERRF"' EXIT

for repo in "${REPOS[@]}"; do
  # stdout only: stderr goes to a file and is shown on failure.
  if ! state="$(gh repo view "$OWNER/$repo" --json isArchived \
      -q .isArchived 2>"$ERRF" </dev/null)"; then
    echo "ERROR: $repo: cannot read live state: $(cat "$ERRF")" >&2
    failed=$((failed + 1))
    continue
  fi

  # Fail closed: archive only on an explicit "false".
  case "$state" in
    true)  echo "SKIP: $repo already archived"; continue ;;
    false) ;;
    *) echo "ERROR: $repo: unexpected isArchived value: '$state'" >&2
       failed=$((failed + 1)); continue ;;
  esac

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "DRY-RUN: gh repo archive $OWNER/$repo --yes"
    continue
  fi

  if ! gh repo archive "$OWNER/$repo" --yes >/dev/null 2>"$ERRF" </dev/null; then
    echo "ERROR: $repo: archive failed: $(cat "$ERRF")" >&2
    failed=$((failed + 1))
    continue
  fi

  # Verify: the exit code alone is not proof for a live action.
  after="$(gh repo view "$OWNER/$repo" --json isArchived \
      -q .isArchived 2>"$ERRF" </dev/null)"
  if [ "$after" = "true" ]; then
    echo "OK: $repo archived"
  else
    echo "ERROR: $repo: archive not confirmed (isArchived: '$after')" >&2
    failed=$((failed + 1))
  fi
done

if [ "$failed" -gt 0 ]; then
  echo "$failed repository archive operation(s) failed" >&2
  exit 1
fi
exit 0
