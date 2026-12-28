#!/usr/bin/env bash
# Usage: check-private-terms.sh [file]   (stdin without a file)
# Exit 0: nothing found; 1: the text holds a private term; 2: the check could not run.
set -euo pipefail

terms="$HOME/.pingsunn-kit/ps-factory/private-terms.txt"
list=""
if [ -e "$terms" ]; then
  list=$(sed -e $'1s/^\xef\xbb\xbf//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^#/d' -e '/^$/d' "$terms") || exit 2
fi
if [ -z "$list" ]; then
  echo "private terms: nothing was checked, no terms in $terms" >&2
  exit 0
fi

text=$(cat -- "${1:--}") || exit 2
found=0
while IFS= read -r term; do
  rc=0
  grep -qiF -e "$term" <<<"$text" || rc=$?
  case $rc in
    0) echo "private term in the text: $term" >&2; found=1 ;;
    1) ;;
    *) exit 2 ;;
  esac
done <<<"$list"
exit "$found"
