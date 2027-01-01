# skills

Claude Code plugins I wrote. Add the marketplace once, then install the ones you want:

```text
/plugin marketplace add PingSunn/skills
/plugin install ps-wiki@pingsunn-skills
```

| Plugin | What it does |
| --- | --- |
| [ps-wiki](#ps-wiki) | Keeps a personal knowledge base (second brain) in Notion: sessions know where it is and write lessons, decisions and facts back; agent rules load from local files. |

ps-factory (an agent team on Orca) was removed on 2026-12-31. Its last version is the tag [`ps-factory-0.5.4`](https://github.com/PingSunn/skills/tree/ps-factory-0.5.4).

## Install scopes

A plugin installs into one of three scopes. `/plugin install` asks which; from a shell, pass `--scope`:

```sh
claude plugin install ps-wiki@pingsunn-skills --scope user     # default
claude plugin install ps-wiki@pingsunn-skills --scope project
claude plugin install ps-wiki@pingsunn-skills --scope local
```

| Scope | Saved in | Who gets it | Use it when |
| --- | --- | --- | --- |
| `user` | `~/.claude/settings.json` | You, in every project on this machine | You want the plugin everywhere. |
| `project` | `<repo>/.claude/settings.json`, committed | Everyone who works in the repo, in every checkout and worktree | The team should share it. Also add the marketplace with `--scope project`, so teammates can install it. |
| `local` | `<repo>/.claude/settings.local.json`, gitignored | You, in this one checkout | You want to try it in one repo without telling the team. |

Uninstall, disable or update with `claude plugin uninstall|disable|update <plugin> --scope <scope>`, using the scope you installed it in.

## Updating

Edit in this clone, bump `version` in the plugin's `.claude-plugin/plugin.json`, push, then on each machine:

```text
/plugin marketplace update pingsunn-skills
```

## Other skills I use

Not published here; install them from their authors.

| Skill | Source |
| --- | --- |
| grilling, grill-me, grill-with-docs, domain-modeling, diagnosing-bugs, improve-codebase-architecture, triage, code-review, tdd, to-spec, to-tickets, implement, wayfinder, research, prototype, retro, handoff, writing-for-agents | [mattpocock/skills](https://github.com/mattpocock/skills) |
| scrutinize | [thananon/9arm-skills](https://github.com/thananon/9arm-skills) |
| stack-diagram | [caru-ini/stack-diagram](https://github.com/caru-ini/stack-diagram) |
| modern-web-guidance | [GoogleChrome/modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance) |
| find-skills | [vercel-labs/skills](https://github.com/vercel-labs/skills) |
| shadcn | [shadcn-ui/ui](https://github.com/shadcn-ui/ui) |
| ui-ux-pro-max | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) |
| use-railway | [railwayapp/railway-skills](https://github.com/railwayapp/railway-skills) |
| diagram-design | [cathrynlavery/diagram-design](https://github.com/cathrynlavery/diagram-design) |
| impeccable | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) (`npx impeccable install`) |
| orca-cli, orca-computer-use, orchestration | bundled with Orca |
| ponytail | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) (Claude Code plugin) |

## ps-wiki

Makes Claude use and feed a knowledge base in Notion without being reminded. Knowledge lives in Notion only, so no machine has to pull, push or resolve conflicts ([ADR 0009](plugins/ps-wiki/docs/adr/0009-notion-is-the-knowledge-base.md)). Needs the claude.ai Notion connector, `jq`, `python3` and `perl`.

1. `/plugin install ps-wiki@pingsunn-skills`
2. Write `~/.pingsunn-kit/ps-wiki/config.json`. Keep the values out of public repos:

   ```json
   {
     "rules_dir": "/absolute/path/to/rules",
     "brain_page": "<URL of the Notion page with your rules for the knowledge base>",
     "projects": "collection://<data source with one page per project>",
     "knowledge": "collection://<data source for lessons and decisions>",
     "global_page": "<URL of the project page for everything that fits no project>"
   }
   ```

   Knowledge needs the properties Name, Summary, Source (text), Status (Unverified, Current, Superseded), Type (Lesson, Decision, ...) and Related to (relation to projects). `rules_dir` holds `agent-rules.md`, `preferences.md` and `projects/<name>.md`. A project file matches a session by a `repo:` frontmatter line (a local path; one line per repo), or else by its name and the repo folder's name.
3. Run `/ps-wiki:setup` on each machine. It checks the config and the import of `agent-rules.md` in `~/.claude/CLAUDE.md`, and installs the background job (launchd on macOS, cron on Linux). Run it again after every plugin update.

| Hook | What it does |
| --- | --- |
| SessionStart | Adds where the knowledge base is, the project name and the project's `## Agent rules`, and any lasting write error. No git and no network call. After a compaction it also queues a Capture. |
| SessionEnd | Queues a Capture. |

The hooks only leave a file in a queue folder, because Orca kills background work when a chat closes. The job runs `claude -p` over the part of the transcript not yet captured and turns it into at most 3 entries per session. A second `claude -p`, with only Notion search, fetch and create, writes them to Knowledge as Unverified. An entry that did not arrive stays in the local queue and is tried again on every run, at least every 15 minutes; after an hour the next session reports it. Written entries are kept in `notion-done/` next to the queue. Rule candidates never go to Notion: they wait in `~/.pingsunn-kit/ps-wiki/proposed-rules.md` for your approval.

A session is not captured when its folder, its repo root or any folder above denies `mcp__claude_ai_Notion` in `.claude/settings.json` or `.claude/settings.local.json`, when it is an Orca bot session under `~/.orca/bots`, or when it has too few prompts. Environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `PS_WIKI_CAPTURE_MODEL` | `sonnet` | Model the Capture and the write to Notion use. |
| `PS_WIKI_CAPTURE_MIN_PROMPTS` | `3` | Minimum prompts you typed in the unread part before a Capture runs. |

| Skill | What it does |
| --- | --- |
| `/ps-wiki:log` | Writes a decision, lesson, fact or a project's current state. |
| `/ps-wiki:query` | Answers a question from Notion, with links. |
| `/ps-wiki:consolidate` | Goes through Unverified, duplicate and stale entries and the proposed rules with you. Say `report only` to change nothing. |
| `/ps-wiki:setup` | Sets up or repairs a machine. |

Version 0.6.2 was the last one that kept the knowledge in a git wiki. This version never reads or writes that wiki.

It replaces Claude Code's auto-memory. The plugin does not change your settings: set `autoMemoryEnabled` to `false` yourself.

Decisions are in [plugins/ps-wiki/docs/adr](plugins/ps-wiki/docs/adr).
