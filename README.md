# skills

Claude Code plugins I wrote. Add the marketplace once, then install the ones you want:

```text
/plugin marketplace add PingSunn/skills
/plugin install ps-factory@pingsunn-skills
```

| Plugin | What it does |
| --- | --- |
| [ps-factory](#ps-factory) | Runs coding work as an agent team on Orca, from one chat. |
| [ps-figcraft](#ps-figcraft) | Turns `!fix` comments in a FigCraft file into design fixes, code and a pull request. |
| [ps-wiki](#ps-wiki) | Runs an LLM-maintained personal wiki (second brain) in a git repo: sessions load its context and write lessons back, a weekly consolidation proposes rules, automatic sync. |
| [ps-linear](#ps-linear) | Triages the Linear inbox: each new ask, what the code already says, and a proposed answer. |

## ps-factory

You describe work in one chat. ps-factory splits it into Stories and Slices, builds each Slice in its own workspace and pull request, checks each one with a fresh QA agent, and hands you one Story pull request to review at the end.

![ps-factory agent team: Owner, Orchestrator, a Manager per Story, a Lead Dev per Slice, Dev and QA sub-agents](docs/ps-factory/agent-team.png)

### Quick start

1. Install with `user` or `project` scope ([why](#install-scopes)): `/plugin install ps-factory@pingsunn-skills`.
2. Open a Claude Code chat in your project's main checkout, in Orca.
3. Run `/ps-factory:init` once, in a repo or in a folder that holds several repos. It writes the Project Policy (`.pingsunn-kit/ps-factory/policy.md`, plus `workspace.md` for a folder of repos), creates the state folder, sets the auto-compact point in `~/.claude/settings.json` (with your OK), checks that `gh` can open pull requests, and adds the repo to Orca.
4. Run `/ps-factory:run` and describe the work, in Thai or English.

| Command | What it does |
| --- | --- |
| `/ps-factory:init` | Sets up a project. Safe to run again: it shows the current policy and changes only what you pick. |
| `/ps-factory:run` | Starts the Orchestrator. Every instruction goes through it. |

### How one Story runs

![How one Story runs: route, plan, build and check each Slice, merge Slice PRs, Story QA, merge the Story PR](docs/ps-factory/story-flow.png)

- **You merge.** Slice pull requests go into the Story Branch, the Story pull request into your Target Branch, and both wait for you unless the Project Policy says otherwise.
- **QA is fresh every round.** Only `blocker` and `should-fix` findings fail a Slice. After 3 failed rounds the Manager decides and the Orchestrator tells you what it decided. After 3 failed Story QA rounds, you decide.
- **The Story PR is a draft from the start**, so you can follow progress in one place. The Story Branch takes in the Target Branch whenever another Story lands.
- **Several repos, one chat.** Run the factory in a folder of repos and one Story can change several of them: one Manager, a Story Branch and Story pull request per repo, merged in the order you set in `workspace.md`.
- **Nothing is lost on `/clear`.** State lives in `~/.pingsunn-kit/ps-factory/<workspace>/`. The plugin's SessionStart hook restores it after `/clear`, compaction or resume. When the Orchestrator says `Checkpoint: safe to /clear.`, clearing it is safe.
- **Usage stays in your hands.** There is no limit on open Stories, but the Orchestrator tells you the count each time. Adding Slices beyond the plan needs your OK.

Roles, rules and the reasons behind them: [CONTEXT.md](plugins/ps-factory/CONTEXT.md), [roles/](plugins/ps-factory/roles) and [docs/adr/](plugins/ps-factory/docs/adr).

**Upgrading from an older ps-factory?** Run `/ps-factory:init` once in each project: it removes the old `npx skills` hook from `~/.claude/settings.json` and moves `.ps-factory/` and `~/.ps-factory/` to their new place under `.pingsunn-kit/ps-factory/`. Stories started on 0.1.x do not resume on 0.2.0. On 0.3.0, `/ps-factory:init` migrates the state to the Workspace format ([ADR 0014](plugins/ps-factory/docs/adr/0014-workspace-of-repos.md)) with your OK.

## ps-figcraft

Three commands that turn comments in a FigCraft file into work. A comment counts when it starts with `!fix`.

| Command | What it does |
| --- | --- |
| `/ps-figcraft:fix` | Fixes the design in FigCraft from open `!fix` threads and replies with what changed. Asks before touching a variable or component used elsewhere. Leaves resolving to you. |
| `/ps-figcraft:code` | Makes the code match the fixed threads on a new branch and stops at the commit. |
| `/ps-figcraft:to-pr` | Opens a pull request with before and after screenshots of the real pages. |

Install: `/plugin install ps-figcraft@pingsunn-skills`. FigCraft must run with `--control 41871` and its MCP server attached (`figcraft-cli mcp --attach 41871`).

## ps-linear

One skill, `/ps-linear:inbox`. It also fires when you say "อ่าน inbox linear" or ask what is new in Linear. It reads each new mention or reply in full, checks the code behind it, and lists every ask with a proposed answer. It replies on Linear only after you decide.

Install: `/plugin install ps-linear@pingsunn-skills`. Needs a Linear MCP server connected.

## Codex in Orca

Add the same marketplace and install either plugin in the Codex profile Orca uses.

```sh
codex plugin marketplace add PingSunn/skills
codex plugin add ps-factory@pingsunn-skills
codex plugin add ps-figcraft@pingsunn-skills
```

Start a new Codex session. Invoke `$ps-factory:init` and choose `auto` for the Project Policy worker agent. New Stories use the Orchestrator’s current client. Existing Stories use their recorded agent until you request a switch. Set `Agent: claude` or `Agent: codex` to use a fixed default for new Stories. Use the `## Claude Workers` and `## Codex Workers` sections to configure models by role for each client. Review the SessionStart hook with `/hooks`, then invoke `$ps-factory:run`. Install the factory in the Codex profile used by Orca workers too.

Attach FigCraft MCP to the Codex session before invoking `$ps-figcraft:fix`, `$ps-figcraft:code`, or `$ps-figcraft:to-pr`. Existing FigCraft mappings and comment state carry over between clients.

## Install scopes

A plugin installs into one of three scopes. `/plugin install` asks which; from a shell, pass `--scope`:

```sh
claude plugin install ps-factory@pingsunn-skills --scope user     # default
claude plugin install ps-factory@pingsunn-skills --scope project
claude plugin install ps-factory@pingsunn-skills --scope local
```

| Scope | Saved in | Who gets it | Use it when |
| --- | --- | --- | --- |
| `user` | `~/.claude/settings.json` | You, in every project on this machine | You want the plugin everywhere. |
| `project` | `<repo>/.claude/settings.json`, committed | Everyone who works in the repo, in every checkout and worktree | The team should share it. Also add the marketplace with `--scope project`, so teammates can install it. |
| `local` | `<repo>/.claude/settings.local.json`, gitignored | You, in this one checkout | You want to try it in one repo without telling the team. |

For **ps-factory**, use `user` or `project`. Managers and Lead Devs run in new worktrees, and a new worktree does not get the gitignored `settings.local.json`, so with `local` the workers would not see the plugin or its hook.

Uninstall, disable or update with `claude plugin uninstall|disable|update <plugin> --scope <scope>`, using the scope you installed it in.

## Updating

Edit in this clone, bump `version` in the plugin's `.claude-plugin/plugin.json`, push, then on each machine:

```text
/plugin marketplace update pingsunn-skills
```

The diagrams are generated by [docs/ps-factory/diagrams.py](docs/ps-factory/diagrams.py); the file says how to re-render them.

## Other skills I use

Not published here; install them from their authors.

| Skill | Source |
| --- | --- |
| ask-matt, code-review, diagnosing-bugs, domain-modeling, grill-me, grill-with-docs, grilling, handoff, implement, improve-codebase-architecture, resolving-merge-conflicts, retro, tdd, to-questionnaire, to-spec, to-tickets, triage, wayfinder, writing-for-agents | [mattpocock/skills](https://github.com/mattpocock/skills) |
| scrutinize | [thananon/9arm-skills](https://github.com/thananon/9arm-skills) |
| stack-diagram | [caru-ini/stack-diagram](https://github.com/caru-ini/stack-diagram) |
| modern-web-guidance | [GoogleChrome/modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance) |
| defuddle, json-canvas, obsidian-bases, obsidian-cli, obsidian-markdown | [kepano/obsidian-skills](https://github.com/kepano/obsidian-skills) |
| find-skills | [vercel-labs/skills](https://github.com/vercel-labs/skills) |
| shadcn | [shadcn/ui](https://github.com/shadcn-ui/ui) |
| impeccable | Impeccable |
| diagram-design | diagram-design |
| reverse-engineer-anything | [morluto/rea](https://github.com/morluto/rea) |
| ui-ux-pro-max | ui-ux-pro-max |
| caveman | caveman (Claude Code plugin) |
| orca-cli | bundled with Orca |
| teach | source not recorded |
| herdr | bundled with Herdr |

## ps-wiki

Keeps a personal wiki in the [LLM-wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) in a git repo, and makes Claude use it without being reminded.

1. `/plugin install ps-wiki@pingsunn-skills`
2. Run `/ps-wiki:setup` on each machine. It finds the wiki (`~/ps-wiki`, or `PS_WIKI_DIR`), clones your wiki repo or scaffolds a new one, offers to convert an Obsidian vault's `[[wikilinks]]`, sets the path and permissions in `~/.claude/settings.json` with your OK, installs the background sync job on macOS, adds the Global agent rules import (`@~/ps-wiki/wiki/agent-rules.md`) to `~/.claude/CLAUDE.md`, and checks everything. Run it again any time; it only fixes what is missing.

| Hook | What it does |
| --- | --- |
| SessionStart | Pulls, then adds the wiki rules, the current project's page summary and its `## Agent rules`, and any sync error to the context. After a compaction it also starts a background Capture. Global agent rules (`wiki/agent-rules.md`) come in through the `~/.claude/CLAUDE.md` import instead (no 10,000-character hook cap); the hook warns when that import is missing. |
| SessionEnd | Starts a background Capture, then commits and pushes in the background. |

Capture runs `claude -p` over the part of the session transcript not yet captured and writes lessons, decisions and facts straight into the wiki, one commit per Capture ([ADR 0006](plugins/ps-wiki/docs/adr/0006-direct-capture-two-hooks-weekly-consolidation.md)). Undo one with `git revert`. Rule candidates are the only thing that waits for you: they go to `proposed-rules.md`. Capture skips Orca bot sessions, ps-factory Manager and Lead Dev sessions, sessions inside the wiki, and sessions with too few prompts. Environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `PS_WIKI_CAPTURE_MODEL` | `sonnet` | Model the Capture uses. |
| `PS_WIKI_CAPTURE_MIN_PROMPTS` | `3` | Minimum prompts you typed in the unread part before a Capture runs. |

| Skill | What it does |
| --- | --- |
| `/ps-wiki:log` | Writes a decision, lesson, fact or a project's current state. |
| `/ps-wiki:query` | Answers a question from the wiki, with links. |
| `/ps-wiki:consolidate` | Merges duplicate lessons, supersedes stale ones, proposes a rule when a lesson recurs in two or more sessions, and goes through `proposed-rules.md` with you. Meant to run weekly; the plugin does not schedule it. |
| `/ps-wiki:lint` | Runs `scripts/lint.sh` (broken links, frontmatter, project pages over 150 lines, stale projects, near-duplicate names, secret-looking patterns, long Agent rules) and adds judgement checks. |
| `/ps-wiki:sync` | Syncs now, or shows the sync status. |
| `/ps-wiki:setup` | Sets up or repairs a machine. |

`index.md` is generated from page frontmatter on every sync; do not edit it.

The wiki replaces Claude Code's auto-memory. The plugin does not change your settings: set `autoMemoryEnabled` to `false` yourself.

Decisions are in [plugins/ps-wiki/docs/adr](plugins/ps-wiki/docs/adr).
