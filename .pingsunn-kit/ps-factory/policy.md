# ps-factory Project Policy

For a Workspace of one Repo: both the Workspace and the Repo rules live here. In a multi-Repo Workspace use `workspace.md` at the Workspace root and `repo-policy.md` in each Repo instead.

## Branches

- Target Branch: `main`

## Limits

- Open Stories at a time: <!-- leave empty for no limit -->
- Heavy builders at a time per host: `2` <!-- agents that write code and run checks at once, on the machine the factory runs on -->

## Workers

- Agent: `auto`

## Claude Workers

Claude model per role, as an alias (`opus`, `sonnet`), never a pinned version, so each role runs on the latest release. Delete a line to use the default shown here. Nothing above `opus`.

- Story Lead: `opus`
- Story Lead, Story under about 300 lines: `sonnet`
- Dev: `sonnet`
- QA: `sonnet`
- Final QA: `sonnet` <!-- must differ from the Story Lead's model: opus after a sonnet Lead -->

## Codex Workers

Optional model overrides using the same role names. An omitted role uses the Codex default for Orca workers or inherits its parent model for sub-agents. `Final QA` needs a model other than the Story Lead's.

## Checks

Commands the Story Lead runs before asking for review, and every QA runs when checking:

- `shellcheck -S warning plugins/ps-factory/scripts/*.sh plugins/ps-factory/tests/*.sh`
- `claude plugin validate plugins/ps-factory`
- `bash plugins/ps-factory/tests/run.sh`
- `shellcheck plugins/ps-wiki/scripts/*.sh`
- `claude plugin validate plugins/ps-wiki`
- `bash plugins/ps-wiki/tests/run.sh` (created by the first ps-wiki Slice; runs the hook scripts against a fixture wiki and fake transcripts, never against `~/ps-wiki`)

## CI

- CI starts: `with QA` <!-- with QA | after QA: only where this Repo's CI cannot run beside QA -->

## Project notes

- The only CI here is a secret scan; the Checks above are the gate.
- Plugins live under `plugins/<name>`; each has its own `docs/adr/` and, for ps-wiki, `GLOSSARY.md`. Bump the plugin's `.claude-plugin/plugin.json` version in the Story pull request.
- Never let a test or script touch the real wiki (`~/ps-wiki`) or `~/.claude/settings.json`; point `PS_WIKI_DIR` and `HOME` at temp dirs.
