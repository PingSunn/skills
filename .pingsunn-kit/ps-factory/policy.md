# ps-factory Project Policy

For a Workspace of one Repo: both the Workspace and the Repo rules live here. In a multi-Repo Workspace use `workspace.md` at the Workspace root and `repo-policy.md` in each Repo instead.

## Branches

- Target Branch: `main`

## Merging

- Slice pull requests into the Story Branch are merged by: `manager` <!-- owner | manager -->
- Story pull requests into the Target Branch are merged by: `owner` <!-- owner | orchestrator -->
- A role other than the owner merges only when the pull request's checks pass and the QA passed it.

## Limits

- Open Stories at a time: <!-- leave empty for no limit -->

## Workers

- Agent: `auto`

## Claude Workers

Claude worker model overrides. Delete a line to use the Claude default.

- Manager: `claude-opus-5-5`
- Lead Dev: `claude-sonnet-5-5`
- Dev: `claude-sonnet-5-5`
- Slice QA: `claude-sonnet-5-5`
- Story QA: `claude-opus-5-5`

## Codex Workers

Optional model overrides using the same role names. An omitted role uses the Codex default for Orca workers or inherits its parent model for sub-agents.

## Checks

Commands every Lead Dev runs before a review request, and every QA runs when checking:

- `shellcheck plugins/ps-wiki/scripts/*.sh`
- `claude plugin validate plugins/ps-wiki`
- `bash plugins/ps-wiki/tests/run.sh` (created by the first ps-wiki Slice; runs the hook scripts against a fixture wiki and fake transcripts, never against `~/ps-wiki`)

## Project notes

- No CI in this repo; the Checks above are the gate.
- Plugins live under `plugins/<name>`; each has its own `docs/adr/` and, for ps-wiki, `GLOSSARY.md`. Bump the plugin's `.claude-plugin/plugin.json` version in the Story pull request.
- Never let a test or script touch the real wiki (`~/ps-wiki`) or `~/.claude/settings.json`; point `PS_WIKI_DIR` and `HOME` at temp dirs.
