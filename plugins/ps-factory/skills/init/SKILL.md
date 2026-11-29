---
name: init
description: Set up a project for PingSunn's software factory (ps-factory) once — Project Policy, state folder and Orca repo. Use when the owner types /ps-factory:init or asks to set up the factory in a project.
---

# /ps-factory:init

Set up a project for the factory once. Ask the owner each value marked *ask*; take the rest from the repo. Running it again is safe: skip each step that is already done.

1. **Project Policy.** If `<repo>/.ps-factory/policy.md` already exists, show the owner its current values and ask which to change; edit only those, never overwrite the file. Otherwise copy [templates/policy.md](../../templates/policy.md) to `<repo>/.ps-factory/policy.md` and fill it in: Target Branch (*ask*: the branch the project develops on, which may be `main`, `dev`, `develop` or another; offer the remote's default branch and any long-lived development branches you find, recommend the one recent pull requests target), who merges Slices and Story pull requests (*ask*; default `owner`), an open-Story limit (default none), the models per role (keep the defaults unless the owner wants otherwise), and the checks (read them from the project's scripts, CI config and `CLAUDE.md` / `AGENTS.md`, then confirm with the owner). Check whether the project's CI skips draft pull requests (Slice pull requests stay draft until QA passes and the Story pull request stays draft until the Story QA passes, see [ADR 0007](../../docs/adr/0007-draft-slice-prs.md)); if it does not, tell the owner and offer the change. Commit it through the project's normal branch rules.
2. **State folder.** Create `~/.ps-factory/<project>/stories/`, a `ledger.md` with the header row from the [Orchestrator role file](../../roles/orchestrator.md), and empty `decisions.md` and `archive.md`.
3. **Legacy hook** (once per machine). <!-- TODO: remove this step and scripts/remove-legacy-hook.sh once no machine has the pre-plugin install left. -->
   The plugin ships the SessionStart hook that restores state after `compact|clear|resume`. Older installs (`npx skills`) added their own copy to `~/.claude/settings.json`, pointing at `~/.claude/skills/ps-factory/scripts/rehydrate.sh`, so it would run twice or fail. If that entry is there, tell the owner and, with their OK, run `bash` on [scripts/remove-legacy-hook.sh](../../scripts/remove-legacy-hook.sh): it removes only that entry, keeps a backup and is safe to run again. Also offer to delete `~/.claude/skills/ps-factory/` if it is still installed.
4. **GitHub access.** Run `gh auth status` and check that the account can push to the repo and open pull requests on it (`gh repo view --json viewerPermission` shows `WRITE`, `MAINTAIN` or `ADMIN`). If not, tell the owner which account `gh` uses and how to fix it (`gh auth login` or `gh auth switch`): Lead Devs and Managers cannot open or mark pull requests without it.
5. **Orca**:
   - `orca repo list --json`: if the repo is missing, `orca repo add --path <repo> --json`.
   - New workspaces must be ready to build and test. If the repo has no setup hook (dependency install, env file copy, local services), propose one in the repo's Orca config and confirm it with the owner before writing it.
6. Tell the owner the factory is ready and how to start: open a chat in the project's main workspace and run `/ps-factory:run`.
