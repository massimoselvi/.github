#!/usr/bin/env bash
# Pin guide for the profile (Requirement 3.5).
# Pinning is not possible through the API: GitHub offers no mutation for it.
# This script reads the current pins with a GraphQL query (read-only), prints
# which repositories to add and remove, and checks the result after you pin.
#
# Rules: 4 to 6 pins, at least 3 Showcase_Repos, no archived pin.
#
# Usage: scripts/pin-repos.sh            print what to add and remove
#        scripts/pin-repos.sh --verify   check the pins, exit 1 on violations
# Exit codes: 0 ok, 1 violations (--verify only), 2 environment error.
# Bash 3.2 compatible. Needs gh with access to the pinned items.
#
# Privacy: this hub is public. The jq filter replaces the name of every
# private repository with "-" before it reaches the shell, so private names are
# never stored, printed or written. Private pins are only counted.
#
# Locale: LC_ALL=C so tool behaviour does not depend on the caller's locale.

LC_ALL=C
export LC_ALL

OWNER="massimoselvi"
SHOWCASE="aws-serverless-reference-architecture ai-augmented-sdlc-playbook laravel-to-serverless-migration adr-rfc-templates"
MIN_PINS=4
MAX_PINS=6
MIN_SHOWCASE=3

MODE="guide"
case "${1:-}" in
  --verify) MODE="verify" ;;
  "") ;;
  *) echo "Usage: $0 [--verify]" >&2; exit 2 ;;
esac

if ! command -v gh >/dev/null 2>&1; then
  echo "ERROR: gh is not installed" >&2
  exit 2
fi

QUERY='query($login: String!) {
  user(login: $login) {
    pinnedItems(first: 10, types: REPOSITORY) {
      nodes { ... on Repository { name isArchived isPrivate } }
    }
  }
}'
FILTER='.data.user.pinnedItems.nodes[]
  | [(if .isPrivate then "-" else .name end), .isArchived, .isPrivate] | @tsv'

ERRF="$(mktemp)"
trap 'rm -f "$ERRF"' EXIT
if ! rows="$(gh api graphql -f query="$QUERY" -f login="$OWNER" \
    -q "$FILTER" 2>"$ERRF" </dev/null)"; then
  echo "ERROR: cannot read pins: $(cat "$ERRF")" >&2
  exit 2
fi

TAB="$(printf '\t')"
total=0          # all pins
private_n=0      # private pins (names withheld)
archived_n=0     # archived pins, public or private
showcase_n=0     # pinned, non-archived Showcase_Repos
pinned_public=" "  # " name " list of public pins
remove_archived="" # public archived pins
keep_other=""      # public, non-archived, non-showcase pins
private_keep=0     # private, non-archived pins

while IFS="$TAB" read -r name archived private; do
  [ -z "$private" ] && continue
  total=$((total + 1))
  if [ "$private" = "true" ]; then
    private_n=$((private_n + 1))
    [ "$archived" = "true" ] && archived_n=$((archived_n + 1))
    [ "$archived" != "true" ] && private_keep=$((private_keep + 1))
    continue
  fi
  pinned_public="$pinned_public$name "
  if [ "$archived" = "true" ]; then
    archived_n=$((archived_n + 1))
    remove_archived="$remove_archived $name"
    continue
  fi
  is_show=0
  for s in $SHOWCASE; do
    [ "$s" = "$name" ] && is_show=1
  done
  if [ "$is_show" -eq 1 ]; then
    showcase_n=$((showcase_n + 1))
  else
    keep_other="$keep_other $name"
  fi
done <<EOF
$rows
EOF

echo "Current pins: $total ($showcase_n Showcase_Repos, $archived_n archived, $private_n private)"
for n in $pinned_public; do
  echo "  - $n"
done
[ "$private_n" -gt 0 ] && echo "  - $private_n private pin(s), names withheld"

if [ "$MODE" = "verify" ]; then
  violations=0
  if [ "$total" -lt "$MIN_PINS" ] || [ "$total" -gt "$MAX_PINS" ]; then
    echo "FAIL: $total pins (need $MIN_PINS to $MAX_PINS)" >&2
    violations=$((violations + 1))
  fi
  if [ "$showcase_n" -lt "$MIN_SHOWCASE" ]; then
    echo "FAIL: $showcase_n Showcase_Repos pinned (need at least $MIN_SHOWCASE)" >&2
    violations=$((violations + 1))
  fi
  if [ "$archived_n" -gt 0 ]; then
    echo "FAIL: $archived_n archived pin(s)" >&2
    violations=$((violations + 1))
  fi
  if [ "$violations" -gt 0 ]; then
    echo "FAIL: $violations violation(s); run $0 to see what to change" >&2
    exit 1
  fi
  echo "OK: $total pins, $showcase_n Showcase_Repos, none archived"
  exit 0
fi

# Guide mode: work out the changes.
to_add=""
add_n=0
for s in $SHOWCASE; do
  case "$pinned_public" in
    *" $s "*) ;;
    *) to_add="$to_add $s"; add_n=$((add_n + 1)) ;;
  esac
done

to_remove="$remove_archived"
remove_n=0
for r in $remove_archived; do remove_n=$((remove_n + 1)); done
remove_private=0

# Make room: the profile holds at most MAX_PINS pins.
after=$((total - archived_n + add_n))
excess=$((after - MAX_PINS))
for o in $keep_other; do
  [ "$excess" -le 0 ] && break
  to_remove="$to_remove $o"
  excess=$((excess - 1))
done
if [ "$excess" -gt 0 ] && [ "$private_keep" -gt 0 ]; then
  remove_private=$excess
  [ "$remove_private" -gt "$private_keep" ] && remove_private="$private_keep"
  excess=$((excess - remove_private))
fi

echo
echo "Add (pin):"
if [ "$add_n" -eq 0 ]; then echo "  (none)"; fi
for a in $to_add; do echo "  + $a"; done
echo "Remove (unpin):"
if [ -z "$to_remove" ] && [ "$remove_private" -eq 0 ]; then echo "  (none)"; fi
for r in $to_remove; do echo "  - $r"; done
[ "$remove_private" -gt 0 ] && echo "  - $remove_private private pin(s), names withheld"
priv_archived=$((archived_n - remove_n))
[ "$priv_archived" -gt 0 ] && echo "  - $priv_archived archived private pin(s), names withheld"

final=$((after - remove_private))
for r in $to_remove; do
  case " $remove_archived " in
    *" $r "*) ;;
    *) final=$((final - 1)) ;;
  esac
done
if [ "$final" -lt "$MIN_PINS" ]; then
  echo "Note: that leaves $final pins; pin $((MIN_PINS - final)) more public, non-archived repo(s) to reach $MIN_PINS."
fi

echo
echo "Target: $MIN_PINS to $MAX_PINS pins, at least $MIN_SHOWCASE Showcase_Repos, none archived."
echo "GitHub has no API to change pins. Do it in the UI:"
echo "  1. Open https://github.com/$OWNER and click 'Customize your pins'."
echo "  2. Tick the repositories to add, untick the ones to remove, then Save."
echo "  3. Run '$0 --verify' to check the result."
exit 0
