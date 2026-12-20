#!/usr/bin/env bash
# Check that this public repository holds no private data before a push.
#
# Fails on:
#   - an email address in any tracked or about-to-be-tracked file;
#   - a phone-number pattern in any such file;
#   - any term in the local denylist, in those files or in a commit message.
#
# The denylist lives outside the repository, at
# ${JOB_PLUGIN_DENYLIST:-~/.config/job-plugin/denylist.txt}: one term per line,
# blank lines and lines starting with # ignored. Terms match whole words,
# ignoring case. Without the file, only emails and phone numbers are checked.
#
# Exit 0 when clean, 1 when anything was found.

set -euo pipefail

root="$(git rev-parse --show-toplevel)"
cd "$root"

denylist="${JOB_PLUGIN_DENYLIST:-$HOME/.config/job-plugin/denylist.txt}"

email_re='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
phone_re='(^|[^0-9])(\+?1[ .-]?)?\(?[0-9]{3}\)?[ .-][0-9]{3}[ .-][0-9]{4}([^0-9]|$)'

failed=0
report() {
  # $1 = kind, then grep -n output lines on stdin
  while IFS= read -r line; do
    printf 'FAIL %s: %s\n' "$1" "$line"
    failed=1
  done
}

# Files that are tracked, or untracked and not ignored (what a commit would add).
files=()
while IFS= read -r f; do
  [ -f "$f" ] && files+=("$f")
done < <(git ls-files --cached --others --exclude-standard)

if [ "${#files[@]}" -eq 0 ]; then
  echo "No files to check."
  exit 0
fi

echo "Checking ${#files[@]} files in $root"

report "email" < <(grep -nIE "$email_re" -- "${files[@]}" || true)
report "phone" < <(grep -nIE "$phone_re" -- "${files[@]}" || true)

if [ -f "$denylist" ]; then
  terms="$(mktemp)"
  trap 'rm -f "$terms"' EXIT
  grep -vE '^[[:space:]]*(#|$)' "$denylist" | sed 's/[[:space:]]*$//' > "$terms" || true
  count="$(wc -l < "$terms" | tr -d ' ')"
  echo "Denylist: $count terms from $denylist"
  if [ "$count" -gt 0 ]; then
    report "denylist" < <(grep -nIiwF -f "$terms" -- "${files[@]}" || true)
    report "denylist (commit message)" < <(
      git log --format='%h %B' HEAD 2>/dev/null | grep -iwF -f "$terms" || true
    )
  fi
else
  echo "WARNING: no denylist at $denylist; checked emails and phone numbers only." >&2
fi

if [ "$failed" -ne 0 ]; then
  echo "check-public: FAILED. Remove the lines above before pushing."
  exit 1
fi

echo "check-public: clean."
