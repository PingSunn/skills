# ps-wiki

The plugin that keeps Ping's wiki (second brain) in sync and feeds it from Claude Code sessions.

## Language

**Wiki**:
The git-synced markdown repo at `PS_WIKI_DIR` that is the single source of truth for Ping's projects, decisions, lessons and preferences.
_Avoid_: brain, vault, auto-memory

**Page**:
One markdown file under `wiki/` with schema frontmatter.

**Global agent rules**:
The Wiki page `wiki/agent-rules.md`: standing instructions every agent follows in every session and project, without asking first.
_Avoid_: global CLAUDE.md, preferences

**Project agent rules**:
The `## Agent rules` section of a project page: standing instructions for how agents work on that project, loaded into every session in that project.
_Avoid_: feedback memory, working agreements

**Preferences**:
The Wiki page `wiki/preferences.md`: defaults (stack, tooling) an agent proposes and confirms with Ping before applying.
_Avoid_: rules

**Capture**:
A background pass over the unread part of a session transcript that writes its lessons, decisions and facts into Pages and its Rule candidates into `proposed-rules.md`.
_Avoid_: auto-memory, extraction

**Captured note**:
A dated bullet a Capture adds under `## Captured` on an existing Page, waiting to be folded into the text.
_Avoid_: draft

**Rule candidate**:
One line in `proposed-rules.md`: a standing instruction proposed by a Capture or a Consolidation that has no effect until Ping approves it.
_Avoid_: draft, proposal

**Consolidation**:
The weekly pass that merges duplicate lessons, supersedes stale ones and turns recurring lessons into Rule candidates.
_Avoid_: lint, cleanup

**Supersede**:
Marking a fact or page as no longer true while keeping it, instead of deleting it.
_Avoid_: delete, overwrite
