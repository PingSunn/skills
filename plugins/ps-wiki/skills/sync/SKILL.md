---
name: sync
description: Sync the user's ps-wiki (second brain) git repo now, or show sync status and errors. Use when the user asks to sync or push the wiki, asks whether it is synced, or a ps-wiki sync error was reported.
disable-model-invocation: true
---

# /ps-wiki:sync

Scripts are in `${CLAUDE_PLUGIN_ROOT}/scripts`. The wiki is `${PS_WIKI_DIR:-$HOME/ps-wiki}`; state is in `${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}`.

- **Sync now:** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/sync.sh" push` (rebuild `index.md`, commit, rebase on the remote, push).
- **Status:** `git -C <wiki> status -sb`, the last 3 commits, and the `sync-error` file in the state folder if it exists.
- **Background job:** installed by `/ps-wiki:setup`. After a plugin update, rerun `bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh" launchd` so the job uses the new scripts; `bash "${CLAUDE_PLUGIN_ROOT}/scripts/install-launchd.sh" uninstall` removes it.

If a sync error says the rebase hit a conflict, show the conflicting files (`git -C <wiki> status`, `git -C <wiki> log origin/main..HEAD`) and ask the user how to resolve it. Never force-push.
