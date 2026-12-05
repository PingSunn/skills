#!/usr/bin/env bash
set -u

. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

cat >/dev/null 2>&1 || true
wiki_ready || exit 0

cat <<EOF
Keep a section titled "Not yet in the wiki" in the summary. List every decision, milestone (merged PR, deploy, release), lesson or fact the user asked to remember from this conversation that was not yet written to $PS_WIKI_DIR (log.md or a wiki page). For each, give the project, the date and one line of substance. Write "none" if everything was already written back.
EOF
