# 0005 — Global agent rules live in the wiki, loaded by a CLAUDE.md import

Partly superseded by [ADR 0009](0009-notion-is-the-knowledge-base.md): the rules are files in the configured rules folder; the import stays.

**Context.** Rules every session must follow lived in `~/.claude/CLAUDE.md` and a hand-ported `~/.codex/AGENTS.md`. Both are machine-local, had drifted apart, and are lost when a machine is reset. `wiki/preferences.md` was read only when a stack choice came up, so a rule put there did not reach ordinary sessions.

**Decision.** Global agent rules live in the Wiki as `wiki/agent-rules.md`, in vendor-neutral Markdown. `~/.claude/CLAUDE.md` holds one import line, `@~/ps-wiki/wiki/agent-rules.md`, written by `setup.sh rules` and checked by `setup.sh check`. SessionStart keeps injecting Project agent rules, and only warns (and points at the page) when the import line is missing. Preferences stay defaults to confirm before applying.

**Why an import, not the hook.** Claude Code caps hook `additionalContext` at 10,000 characters and past that shows only a 2,000-character preview. The global rules (about 7,500 characters) plus the hook's own text and the longest Project agent rules (about 4,000) exceed it. A CLAUDE.md import has no such cap. It was tested on 2026-12-14: both `@~/...` and `@/Users/...` paths under `$HOME` load in a new session; a path under `/private/tmp` did not, so `setup.sh rules` warns when the wiki is outside `$HOME`.

**Considered options.** Inject global and project rules through SessionStart and keep both under 10,000 characters (a hard budget that grows tighter with every rule); have the hook print only the page path and trust the model to read it (not guaranteed); keep rules in each vendor's global file (drift and loss on reset, the problem this fixes). Other agents (Gemini CLI `@import`) can import the same page later; Codex has no import and is not used.
