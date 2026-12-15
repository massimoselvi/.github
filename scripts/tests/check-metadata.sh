#!/usr/bin/env bash
# Property 1: topic tag count within bounds (Requirements 2.2, 2.4).
# For every row of the metadata file: 2..6 topics, each matching
# ^[a-z0-9][a-z0-9-]{0,49}$. Also checks the exact set of 13 Metadata_Targets
# (no duplicates, no extras), and a non-empty description of at most 350 chars.
# Usage: scripts/tests/check-metadata.sh [path-to-tsv]
# Bash 3.2 compatible. No network calls.
#
# Locale: the script pins LC_ALL=C so that grep ranges and tool behaviour do
# not depend on the caller's locale (UTF-8 locales are not guaranteed to be
# installed). In the C locale ${#var} counts bytes, so the description length
# is computed in characters by counting every byte that is not a UTF-8
# continuation byte (0x80-0xBF). GitHub's 350 limit is in characters.

LC_ALL=C
export LC_ALL

DATA="${1:-$(cd "$(dirname "$0")/.." && pwd)/repo-metadata.tsv}"
if [ ! -f "$DATA" ]; then
  echo "ERROR: data file not found: $DATA" >&2
  exit 2
fi

TARGETS=".github massimoselvi massimoselvi.github.io aws-lambda-golang-todo-app serverless-todo-api-go pnpm-monorepo-starter-kit seatlock django_official_tutorial so-elegant iView iView-first vue-playground TravisCI-test"

TAB="$(printf '\t')"
violations=0
rows=0
seen=" "
lineno=0
crlf=0
CR="$(printf '\r')"

fail() {
  echo "$DATA:$lineno: $1" >&2
  violations=$((violations + 1))
}

# Pathname expansion off: topics are split unquoted and must never glob.
set -f
while IFS= read -r line || [ -n "$line" ]; do
  lineno=$((lineno + 1))
  # CRLF: strip the trailing carriage return, report once after the loop.
  case "$line" in
    *"$CR") crlf=1; line="${line%"$CR"}" ;;
  esac
  case "$line" in ""|"#"*) continue ;; esac
  # Split on single tabs by hand: read would collapse empty fields.
  repo="${line%%"$TAB"*}"
  desc=""; topics=""; extra=""
  case "$line" in
    *"$TAB"*)
      rest="${line#*"$TAB"}"
      desc="${rest%%"$TAB"*}"
      case "$rest" in
        *"$TAB"*)
          rest="${rest#*"$TAB"}"
          topics="${rest%%"$TAB"*}"
          case "$rest" in *"$TAB"*) extra="${rest#*"$TAB"}" ;; esac
          ;;
      esac
      ;;
  esac
  rows=$((rows + 1))

  # Target membership and duplicates
  known=0
  for t in $TARGETS; do
    [ "$t" = "$repo" ] && known=1
  done
  [ "$known" -eq 0 ] && fail "'$repo' is not a Metadata_Target"
  case "$seen" in
    *" $repo "*) fail "duplicate target '$repo'" ;;
  esac
  seen="$seen$repo "

  # A tab inside a description shows up as an extra column. Report only that
  # and skip the description/topic checks, which would be misleading.
  if [ -n "$extra" ]; then
    fail "'$repo': extra tab-separated column (tab inside the description?)"
    continue
  fi

  # Description (length in characters, see header)
  if [ -z "$desc" ]; then
    fail "'$repo': empty description"
  else
    dlen="$(printf '%s' "$desc" | tr -d '\200-\277' | wc -c | tr -d ' ')"
    [ "$dlen" -gt 350 ] && fail "'$repo': description is $dlen characters (max 350)"
  fi

  # Topics
  if [ -z "$topics" ]; then
    fail "'$repo': no topics (need 2 to 6)"
    continue
  fi
  count=0
  oldifs="$IFS"; IFS=','
  for tag in $topics; do
    count=$((count + 1))
    if ! printf '%s\n' "$tag" | grep -Eq '^[a-z0-9][a-z0-9-]{0,49}$'; then
      fail "'$repo': invalid topic '$tag' (must match ^[a-z0-9][a-z0-9-]{0,49}\$)"
    fi
  done
  IFS="$oldifs"
  case "$topics" in
    *,|,*|*,,*) fail "'$repo': empty topic in list '$topics'" ;;
  esac
  if [ "$count" -lt 2 ] || [ "$count" -gt 6 ]; then
    fail "'$repo': $count topics (need 2 to 6)"
  fi
done < "$DATA"
set +f

if [ "$crlf" -eq 1 ]; then
  echo "$DATA: CRLF line endings detected (convert to LF)" >&2
  violations=$((violations + 1))
fi

for t in $TARGETS; do
  case "$seen" in
    *" $t "*) ;;
    *) echo "$DATA: missing Metadata_Target '$t'" >&2; violations=$((violations + 1)) ;;
  esac
done

if [ "$violations" -gt 0 ]; then
  echo "FAIL: $violations violation(s) in $DATA" >&2
  exit 1
fi
echo "OK: $rows rows in $DATA satisfy Property 1 (2-6 valid topics) and the target set"
exit 0
