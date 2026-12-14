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
A background pass over the unread part of a session transcript that turns durable facts into Drafts.
_Avoid_: auto-memory, extraction

**Draft**:
One candidate change to the Wiki proposed by a Capture: its kind, its target Page, the proposed text and a short evidence quote. A Draft never changes a Page by itself.
_Avoid_: candidate, memory

**Draft kind**:
One of decision, lesson, project update, fact, agent rule. In a Draft's `kind` and in Capture they are written `decision`, `lesson`, `project-update`, `fact`, `agent-rule`.

**Inbox**:
The `inbox/` folder of the Wiki that holds Drafts waiting for Review.

**Review**:
Ping going through the Inbox and approving, editing or rejecting each Draft.

**Promote**:
Writing an approved Draft into its target Page and removing it from the Inbox.
_Avoid_: merge, apply

**Supersede**:
Marking a fact or page as no longer true while keeping it, instead of deleting it.
_Avoid_: delete, overwrite
