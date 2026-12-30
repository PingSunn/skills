# skills

Claude Code plugins I wrote. Add the marketplace once, then install the ones you want:

```text
/plugin marketplace add PingSunn/skills
/plugin install ps-wiki@pingsunn-skills
```

| Plugin | What it does |
| --- | --- |
| [ps-wiki](#ps-wiki) | Runs an LLM-maintained personal wiki (second brain) in a git repo: sessions load its context and write lessons back, a weekly consolidation proposes rules, automatic sync. |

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

Keeps a personal wiki in the [LLM-wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) in a git repo, and makes Claude use it without being reminded.

1. `/plugin install ps-wiki@pingsunn-skills`
2. Run `/ps-wiki:setup` on each machine. It finds the wiki (`~/ps-wiki`, or `PS_WIKI_DIR`), clones your wiki repo or scaffolds a new one, offers to convert an Obsidian vault's `[[wikilinks]]`, sets the path and permissions in `~/.claude/settings.json` with your OK, installs the background sync job on macOS, adds the Global agent rules import (`@~/ps-wiki/wiki/agent-rules.md`) to `~/.claude/CLAUDE.md`, and checks everything. Run it again any time; it only fixes what is missing.

| Hook | What it does |
| --- | --- |
| SessionStart | Asks the background job for a sync, then adds the wiki rules, the current project's page summary and its `## Agent rules`, and any sync error to the context. After a compaction it also queues a Capture. Global agent rules (`wiki/agent-rules.md`) come in through the `~/.claude/CLAUDE.md` import instead (no 10,000-character hook cap); the hook warns when that import is missing. |
| SessionEnd | Queues a Capture and a sync. |

The hooks only leave a file in a queue folder. A launchd job picks it up within about 10 seconds, runs the Capture, commits, rebases and pushes; it also syncs every 15 minutes ([ADR 0008](plugins/ps-wiki/docs/adr/0008-background-job-owns-capture-and-sync.md)). Where the job is not installed, the hooks do the work themselves as detached processes.

Capture runs `claude -p` over the part of the session transcript not yet captured and writes lessons, decisions and facts straight into the wiki, one commit per Capture ([ADR 0006](plugins/ps-wiki/docs/adr/0006-direct-capture-two-hooks-weekly-consolidation.md)). Undo one with `git revert`. Rule candidates are the only thing that waits for you: they go to `proposed-rules.md`. Capture skips Orca bot sessions, ps-factory Story Lead and Final QA sessions (and Manager and Lead Dev sessions from before ps-factory 0.5.0), sessions inside the wiki, and sessions with too few prompts. Environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `PS_WIKI_CAPTURE_MODEL` | `sonnet` | Model the Capture uses. |
| `PS_WIKI_CAPTURE_MIN_PROMPTS` | `3` | Minimum prompts you typed in the unread part before a Capture runs. |

| Skill | What it does |
| --- | --- |
| `/ps-wiki:log` | Writes a decision, lesson, fact or a project's current state. |
| `/ps-wiki:query` | Answers a question from the wiki, with links. |
| `/ps-wiki:consolidate` | Merges duplicate lessons, supersedes stale ones, folds Captured notes into their pages, and goes through `proposed-rules.md` with you. Say `report only` to see what it would change without writing. Meant to run weekly; the plugin does not schedule it. |
| `/ps-wiki:lint` | Runs `scripts/lint.sh` (broken links, frontmatter, project pages over 150 lines, stale projects, near-duplicate names, secret-looking patterns, long Agent rules, and a warning for knowledge pages without `sources`) and adds judgement checks. |
| `/ps-wiki:sync` | Syncs now, or shows the sync status. |
| `/ps-wiki:setup` | Sets up or repairs a machine. |

`index.md` is generated from page frontmatter on every sync; do not edit it.

The wiki replaces Claude Code's auto-memory. The plugin does not change your settings: set `autoMemoryEnabled` to `false` yourself.

Decisions are in [plugins/ps-wiki/docs/adr](plugins/ps-wiki/docs/adr).
