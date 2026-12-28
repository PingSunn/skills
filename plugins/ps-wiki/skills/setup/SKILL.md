---
name: setup
description: Set up or repair ps-wiki on this machine - find, clone or scaffold the wiki repo, migrate an Obsidian vault, set PS_WIKI_DIR and permissions, install background sync, then verify. Safe to run again.
disable-model-invocation: true
---

# /ps-wiki:setup

Scripts are in `${CLAUDE_PLUGIN_ROOT}/scripts`. Every step is safe to repeat: check first, change only what is missing, never delete user data, never force-push.

## 1. Find the wiki

The path is `$PS_WIKI_DIR`, default `~/ps-wiki`. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh" check` and read its tab-separated `status  item  detail` lines.

- **Wiki exists and is a git repo:** go to step 2.
- **Path missing:** run `bash .../setup.sh remote`. It prints the wiki repo URL from `PS_WIKI_REMOTE`, or finds `<gh login>/brain`, `/ps-wiki` or `/wiki` on GitHub.
  - Found: clone it without asking: `bash .../setup.sh clone`. Say which repo was cloned.
  - Not found (exit 3): ask the user (one question) whether to clone a repo (ask for the URL, then `setup.sh clone <url>`), use a folder elsewhere (ask for the path), or start a new wiki here.
  - Elsewhere: use that path as `PS_WIKI_DIR` for every later command and set it in step 3.
  - New: `bash .../setup.sh scaffold`, then ask whether to create a private GitHub repo for it (`gh repo create <name> --private --source <path> --push`); do it only on a yes.
- **Folder exists but has no `SCHEMA.md`/`index.md`:** offer `setup.sh scaffold`; it only adds missing files.

## 2. Migrate leftovers

- `obsidian` or `links` warnings: offer `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/convert-wikilinks.py" <wiki> --dry-run` first, show the counts, and run it for real only on a yes. Then `bash .../check-links.sh <wiki>`. Removing `.obsidian/` is the user's call; ask.
- `union-merge` warning: `setup.sh scaffold` adds the missing `merge=union` lines (`index.md`, `proposed-rules.md`) and the `.gitignore` entries without touching existing files.

## 3. Settings (ask before editing `~/.claude/settings.json`)

- If the wiki is not at `~/ps-wiki`, add `"PS_WIKI_DIR": "<path>"` to the `env` block; the hooks read it.
- Add `Read(/<abs-path>/**)` and `Edit(/<abs-path>/**)` (absolute path with a leading `//`, as in `Read(//Users/me/ps-wiki/**)`) to `permissions.allow` if missing, so write-back does not prompt.
- Show the exact JSON change before writing it. The env change takes effect in new sessions.

## 4. Global agent rules

If `rules` is not `ok`: `bash .../setup.sh rules`. It appends `@~/<wiki>/wiki/agent-rules.md` to `~/.claude/CLAUDE.md` (creating the file if needed) and never removes anything. If `wiki/agent-rules.md` is missing, run `setup.sh scaffold` first. Takes effect in new sessions.

## 5. Background sync

On macOS, if `launchd` is not `ok`: `PS_WIKI_DIR=<path> bash .../setup.sh launchd`. Where nobody is logged in to the desktop (a headless Mac) it installs nothing itself: it prints a `sudo` command, which the user runs in their own terminal. Elsewhere, tell the user to schedule `bash .../sync.sh push` with cron or systemd every 15 minutes.

## 6. Verify and report

Run `setup.sh check` again (with `PS_WIKI_DIR` set if it is not the default). Show the result as a short table. For any `fail`:

- `remote`: push without a prompt failed. Suggest `ssh -T git@github.com` or `gh auth status` in their own terminal; do not try to fix credentials.
- `env`: step 3 was skipped or the session predates it.
- `hook`: show the script's stderr.

Done when `check` exits 0, or every remaining `fail` is explained to the user with the command that fixes it.
