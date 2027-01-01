---
name: setup
description: Set up or repair ps-wiki on this machine - the local Notion config, the Global agent rules import and the background job, then verify. Safe to run again.
disable-model-invocation: true
---

# /ps-wiki:setup

Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh" check` and fix each tab-separated `status  item  detail` line that is not `ok`:

- **config:** `${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}/config.json` needs five strings: `rules_dir` (absolute path of the folder with `agent-rules.md`, `preferences.md` and `projects/`), `brain_page` and `global_page` (Notion page URLs), `projects` and `knowledge` (`collection://` data source URLs). If the user keeps them in a setup repo, run that repo's setup; otherwise ask for the values. Never commit them to a public repo.
- **rules:** add the import line that `check` prints to `~/.claude/CLAUDE.md`, with the user's OK.
- **job:** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh" job`. Run it again after every plugin update. On macOS it installs a launchd job; on a Mac without a desktop login it prints a `sudo` command for the user's own terminal. On Linux it adds a line to the user's crontab, which needs a running cron.
- **notion:** the last write failed. The background job needs the claude.ai Notion connector in `claude -p` on this machine; `capture.log` next to the config has the details.

Done when `check` exits 0. `setup.sh job-uninstall` removes the job.
