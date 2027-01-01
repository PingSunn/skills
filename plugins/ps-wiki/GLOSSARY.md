# ps-wiki

The plugin that feeds Ping's knowledge base in Notion from Claude Code sessions and loads the agent rules.

## Language

**Agent Brain**:
The Notion page that holds the two data sources below and the rules for using them.
_Avoid_: wiki, vault, auto-memory

**Projects & Systems**:
The Notion data source with one page per project or machine: what is true now.

**Knowledge**:
The Notion data source of lessons, decisions, guides and people.

**Entry**:
One page in Knowledge. It is Unverified until Ping approves it or an independent check is named in its Source.

**Rules folder**:
The local folder with the Global agent rules, the Preferences and one file of Project agent rules per project.

**Global agent rules**:
`agent-rules.md` in the Rules folder: standing instructions every agent follows in every session and project, without asking first.
_Avoid_: global CLAUDE.md, preferences

**Project agent rules**:
The `## Agent rules` section of `projects/<name>.md` in the Rules folder, loaded into every session in that project.
_Avoid_: feedback memory, working agreements

**Preferences**:
`preferences.md` in the Rules folder: defaults (stack, tooling) an agent proposes and confirms with Ping before applying.
_Avoid_: rules

**Capture**:
A background pass over the unread part of a session transcript that queues its lessons, decisions and facts as Entries and its Rule candidates into `proposed-rules.md`.
_Avoid_: auto-memory, extraction

**Push**:
The background step that writes queued Entries to Knowledge.
_Avoid_: sync

**Rule candidate**:
One line in the local `proposed-rules.md`: a standing instruction proposed by a Capture that has no effect until Ping approves it.
_Avoid_: draft, proposal

**Consolidation**:
The review of Unverified, duplicate and stale Entries and of Rule candidates with Ping.
_Avoid_: lint, cleanup

**Supersede**:
Marking an Entry as no longer true while keeping it, instead of deleting it.
_Avoid_: delete, overwrite
