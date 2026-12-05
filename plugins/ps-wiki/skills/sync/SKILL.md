---
name: sync
description: Sync the user's ps-wiki (second brain) git repo now, show sync status or errors, or install the background sync job. Use when the user asks to sync or push the wiki, asks whether it is synced, or a ps-wiki sync error was reported.
disable-model-invocation: true
---

# /ps-wiki:sync

Scripts are in `${CLAUDE_PLUGIN_ROOT}/scripts`. The wiki is `${PS_WIKI_DIR:-$HOME/ps-wiki}`; state is in `${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}`.

- **Sync now:** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" push` (commit, rebase on the remote, push).
- **Status:** `git -C <wiki> status -sb`, the last 3 commits, and the `sync-error` file in the state folder if it exists.
- **Background job (macOS):** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/install-launchd.sh" install 900` installs a launchd job that syncs every 15 minutes; `... uninstall` removes it. Run it again after a plugin update so the job uses the new scripts.

If a sync error says the rebase hit a conflict, show the conflicting files (`git -C <wiki> status`, `git -C <wiki> log origin/main..HEAD`) and ask the user how to resolve it. Never force-push.
