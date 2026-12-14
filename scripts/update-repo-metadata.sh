#!/usr/bin/env bash
# Set description (only when empty) and topics (only when none exist) on the
# repositories listed in repo-metadata.tsv. Compatible with Bash 3.2.
# Usage: scripts/update-repo-metadata.sh [--dry-run]
# Reads live state with gh (read-only); --dry-run makes no change.

OWNER="massimoselvi"
DRY_RUN=0
case "${1:-}" in
  --dry-run) DRY_RUN=1 ;;
  "") ;;
  *) echo "Usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

DATA="$(cd "$(dirname "$0")" && pwd)/repo-metadata.tsv"
if [ ! -f "$DATA" ]; then
  echo "ERROR: data file not found: $DATA" >&2
  exit 2
fi

failed=0
TAB="$(printf '\t')"

while IFS="$TAB" read -r repo desc topics || [ -n "$repo" ]; do
  case "$repo" in ""|"#"*) continue ;; esac

  if ! live_desc="$(gh repo view "$OWNER/$repo" --json description -q .description 2>&1)"; then
    echo "WARN: $repo: cannot read description: $live_desc" >&2
    failed=$((failed + 1))
    continue
  fi
  if ! live_topics="$(gh repo view "$OWNER/$repo" --json repositoryTopics -q '.repositoryTopics | length' 2>&1)"; then
    echo "WARN: $repo: cannot read topics: $live_topics" >&2
    failed=$((failed + 1))
    continue
  fi

  args=()
  if [ -z "$live_desc" ]; then
    args+=(--description "$desc")
  fi
  if [ "$live_topics" = "0" ]; then
    oldifs="$IFS"; IFS=','
    for t in $topics; do args+=(--add-topic "$t"); done
    IFS="$oldifs"
  fi

  if [ "${#args[@]}" -eq 0 ]; then
    echo "SKIP: $repo already has description and topics"
    continue
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    printf 'DRY-RUN: gh repo edit %s/%s' "$OWNER" "$repo"
    printf ' %q' "${args[@]}"
    printf '\n'
    continue
  fi

  if out="$(gh repo edit "$OWNER/$repo" "${args[@]}" 2>&1)"; then
    echo "OK: $repo updated"
  else
    echo "WARN: $repo: update failed: $out" >&2
    failed=$((failed + 1))
  fi
done < "$DATA"

if [ "$failed" -gt 0 ]; then
  echo "$failed repository update(s) failed" >&2
  exit 1
fi
exit 0
