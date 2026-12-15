#!/usr/bin/env bash
# Property 2: showcase README structural completeness (Requirement 3.6).
# Fetches the README of each showcase repository with `gh api` and checks:
#   1. a non-empty one-line purpose statement is the first content line after
#      the title (not a heading, comment, list item or badge placeholder);
#   2. the CI badge placeholder comment is present;
#   3. a "## Table of Contents" heading is present.
# All repositories are checked before exiting; exit 1 if any check fails,
# exit 2 if a README cannot be fetched.
# Usage: scripts/tests/check-showcase-readmes.sh
# Bash 3.2 compatible. Requires an authenticated `gh`.

LC_ALL=C
export LC_ALL

OWNER="massimoselvi"
REPOS="aws-serverless-reference-architecture ai-augmented-sdlc-playbook laravel-to-serverless-migration adr-rfc-templates"
BADGE='<!-- CI badge: add after setting up GitHub Actions -->'

if ! command -v gh >/dev/null 2>&1; then
  echo "ERROR: gh CLI not found" >&2
  exit 2
fi

violations=0
fetch_errors=0
checked=0
tmp="$(mktemp "${TMPDIR:-/tmp}/showcase-readme.XXXXXX")" || exit 2
trap 'rm -f "$tmp" "$tmp.n" "$tmp.err" "$tmp.nf"' EXIT

fail() {
  echo "$OWNER/$1: $2" >&2
  violations=$((violations + 1))
}

for repo in $REPOS; do
  if ! gh api "repos/$OWNER/$repo/readme" -H "Accept: application/vnd.github.raw" > "$tmp" 2> "$tmp.err"; then
    # Short single-line reason from gh stderr; redact token-like strings.
    reason="$(tr '\r\n' '  ' < "$tmp.err" | sed -E 's/(gh[pousr]_|github_pat_)[A-Za-z0-9_]+/[redacted]/g; s/([Tt]oken|[Bb]earer|[Aa]uthorization:?)[[:space:]]+[A-Za-z0-9._-]{16,}/\1 [redacted]/g; s/[[:space:]]+/ /g; s/^ //; s/ $//' | cut -c1-200)"
    echo "$OWNER/$repo: could not fetch README${reason:+ ($reason)}" >&2
    fetch_errors=$((fetch_errors + 1))
    continue
  fi
  checked=$((checked + 1))
  # Normalise CRLF
  tr -d '\r' < "$tmp" > "$tmp.n" && mv "$tmp.n" "$tmp"

  # Purpose line: first non-blank line after the first H1 title.
  purpose="$(awk '
    !title { if ($0 ~ /^# /) title = 1; next }
    $0 ~ /[^[:space:]]/ { print; exit }
  ' "$tmp")"
  if [ -z "$purpose" ]; then
    fail "$repo" "missing purpose line (no content after the title)"
  else
    case "$purpose" in
      "#"*|"<!--"*|"- "*|"* "*|"["*|"!["*|"|"*|">"*)
        fail "$repo" "missing purpose line (first line after the title is: $purpose)" ;;
    esac
  fi

  # Copy without fenced code blocks (``` or ~~~) for the badge/ToC checks.
  # CommonMark rules: 0-3 space indent; the closing fence uses the same
  # character, is at least as long as the opener and has only trailing
  # whitespace after it. Indent/length are counted manually (no intervals).
  awk '
    {
      n = 0
      while (n < 4 && substr($0, n + 1, 1) == " ") n++
      rest = substr($0, n + 1)
      c = substr(rest, 1, 1)
      len = 0
      isf = 0
      if (n <= 3 && (c == "`" || c == "~")) {
        while (substr(rest, len + 1, 1) == c) len++
        if (len >= 3) isf = 1
      }
      if (fence == "") {
        if (isf) { fence = c; flen = len; next }
        print
        next
      }
      if (isf && c == fence && len >= flen && substr(rest, len + 1) ~ /^[ \t]*$/) fence = ""
    }
  ' "$tmp" > "$tmp.nf"

  grep -Fxq -- "$BADGE" "$tmp.nf" || fail "$repo" "missing CI badge placeholder comment"
  grep -Eq '^## Table of Contents[[:space:]]*$' "$tmp.nf" || fail "$repo" "missing '## Table of Contents' heading"
done

if [ "$fetch_errors" -gt 0 ]; then
  echo "FAIL: $fetch_errors README(s) could not be fetched" >&2
  [ "$violations" -gt 0 ] && exit 1
  exit 2
fi
if [ "$violations" -gt 0 ]; then
  echo "FAIL: $violations violation(s) across showcase READMEs" >&2
  exit 1
fi
echo "OK: $checked showcase READMEs satisfy Property 2 (purpose line, CI badge placeholder, Table of Contents)"
exit 0
