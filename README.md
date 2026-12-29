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

You describe work in one chat. ps-factory gives each Story to one agent that plans it, builds it in its own workspace and opens a pull request, has a fresh QA agent check it while CI runs, and tells you once when it is ready for you to review and merge.

![ps-factory agent team: Owner, Orchestrator, a Story Lead per Story, Dev and QA sub-agents, and a Final QA when needed](docs/ps-factory/agent-team.png)

### Quick start

1. Install with `user` or `project` scope ([why](#install-scopes)): `/plugin install ps-factory@pingsunn-skills`.
2. Open a Claude Code chat in your project's main checkout, in Orca.
3. Run `/ps-factory:init` once, in a repo or in a folder that holds several repos. It writes the Project Policy (`.pingsunn-kit/ps-factory/policy.md`, plus `workspace.md` for a folder of repos), creates the state folder, sets the auto-compact point in `~/.claude/settings.json` (with your OK), checks that `gh` can open pull requests, and adds the repo to Orca.
4. Run `/ps-factory:run` and describe the work, in Thai or English. It also works in an Orca bot's chat: name the project there.

| Command | What it does |
| --- | --- |
| `/ps-factory:init` | Sets up a project. Safe to run again: it shows the current policy and changes only what you pick. |
| `/ps-factory:run` | Starts the Orchestrator. Every instruction goes through it. |

### How one Story runs

![How one Story runs: route, plan, build and open the PR, QA and CI at the same time, one notification, you merge](docs/ps-factory/story-flow.png)

- **You merge.** No agent merges a pull request. You hear about each one once, when QA and CI have both passed.
- **One Story, one branch, one pull request.** A Story is split into Slices, each with its own pull request, only when it spans repos or has parts that are really built at the same time. A Slice that depends on another does not wait for your merge; it starts from the other one's branch.
- **QA is fresh every round and runs beside CI.** Later rounds check only what changed. Only `blocker` and `should-fix` findings fail a round. After 3 failed rounds, you decide. A Story with Slices, or one that touches money, gets its final check from a separate agent on another model.
- **Questions reach you directly.** A Story Lead asks the agent you are talking to, and waits for your answer.
- **Several repos, one chat.** Run the factory in a folder of repos and one Story can change several of them, with a branch and a pull request per repo, merged in the order you set in `workspace.md`.
- **Bot or ordinary session.** In a bot's chat, each Story is an Item, and your review or merge wakes the bot. An ordinary session has no Items and nothing wakes it, so it looks at the open pull requests when you write.
- **Nothing is lost on `/clear`.** Each Story has its notes in `~/.pingsunn-kit/ps-factory/<workspace>/stories/`. The plugin's SessionStart hook points back to them after `/clear`, compaction or resume.
- **Private names stay out of public pull requests.** List them in `~/.pingsunn-kit/ps-factory/private-terms.txt` on the machine the factory runs on, one term per line (`#` starts a comment line). The Story Lead checks each title and body against it before sending them to a public repo. You write the file; the plugin never creates it, and without it nothing is checked.
- **Usage stays in your hands.** By default 2 agents build at a time on one machine and other Stories wait in a queue. Change it in the Project Policy.

Roles, rules and the reasons behind them: [CONTEXT.md](plugins/ps-factory/CONTEXT.md), [roles/](plugins/ps-factory/roles) and [docs/adr/](plugins/ps-factory/docs/adr).

**Upgrading to 0.5.0?** Finish or close your open Stories first: a Story that has a Manager cannot continue under 0.5.0. Then run `/ps-factory:init` once in each project to update its Project Policy: the merging rules go away, `Manager` becomes `Story Lead`, `Lead Dev` goes away, `Slice QA` and `Story QA` become `QA` and `Final QA`. Until you do, the factory ignores the old lines and uses the defaults ([ADR 0016](plugins/ps-factory/docs/adr/0016-two-levels-story-lead.md)).

On a much older version, `/ps-factory:init` also removes the old `npx skills` hook from `~/.claude/settings.json` and moves `.ps-factory/` and `~/.ps-factory/` to their new place under `.pingsunn-kit/ps-factory/`.

### Run the factory on another machine

The whole factory runs on one machine: the Orchestrator, its workers, the workspaces and the Story Notes. That can be a headless Orca server, with your laptop paired to it as the screen. Open the chat on that server and run `/ps-factory:run` there. Starting workers on another machine from a laptop chat (`--on`) is not supported.

Set these up on that machine, and run each check in an Orca terminal **on it**, because that is where the agents run:

| Needed | Check |
| --- | --- |
| Orca server running | `orca status --environment local` says `runtimeState: ready`. Without a desktop login, `orca serve` needs `ORCA_SERVE_RUNTIME=orcad` (see `orca serve --help`) |
| The shell is not pointed at another Orca | `echo "${ORCA_ENVIRONMENT:-none}"` prints `none` |
| Tools for the hooks and scripts | `command -v git gh jq python3` prints four paths |
| Each repo cloned and registered | `orca repo list` shows it; add one with `orca repo add --path <repo>` |
| Agent signed in, git can fetch and push | `orca vm env doctor --path <repo>` reports 0 failed |
| Codex signed in, if you use it | `orca agent models --agent codex` lists models |
| `gh` can open pull requests | `gh auth status`, then `gh repo view --json viewerPermission` in the repo |
| Plugins, in `user` or `project` scope | `claude plugin list` shows `ps-factory` 0.5.1 or later, and `ps-wiki` if you use it |
| The wiki checkout and its sync, if you use ps-wiki | `/ps-wiki:setup`: its last step runs `setup.sh check`, where `remote`, `launchd` and `last-sync` must be `ok`. Without a desktop login it prints one `sudo` command for you to run |
| The project set up for the factory | `/ps-factory:init` |

Run the checks again after the machine restarts: a sign-in kept in the macOS login keychain may not be readable until someone logs in.

**Moving a project to that machine.** Finish or close its open Stories where they started: their notes name workspaces and workers of that machine. The repo policies come with the clone. For a folder of repos, copy `.pingsunn-kit/ps-factory/workspace.md` over too, since it is in no repo. `Heavy builders at a time per host` counts for one project, so lower it if several projects or people share the machine.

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

For **ps-factory**, use `user` or `project`. Story Leads run in new worktrees, and a new worktree does not get the gitignored `settings.local.json`, so with `local` the workers would not see the plugin or its hook.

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

Capture runs `claude -p` over the part of the session transcript not yet captured and writes lessons, decisions and facts straight into the wiki, one commit per Capture ([ADR 0006](plugins/ps-wiki/docs/adr/0006-direct-capture-two-hooks-weekly-consolidation.md)). Undo one with `git revert`. Rule candidates are the only thing that waits for you: they go to `proposed-rules.md`. Capture skips Orca bot sessions, ps-factory Story Lead and Final QA sessions (and Manager and Lead Dev sessions from before ps-factory 0.5.0), sessions inside the wiki, and sessions with too few prompts. Environment variables:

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
