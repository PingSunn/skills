# skills

Claude Code plugins I wrote. Add the marketplace once:

```text
/plugin marketplace add PingSunn/skills
```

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

For **ps-factory**, use `user` or `project`. Leads and Devs run in new worktrees, and a new worktree does not get the gitignored `settings.local.json`, so with `local` the workers would not see the plugin or its hook.

Uninstall, disable or update with `claude plugin uninstall|disable|update <plugin> --scope <scope>`, using the scope you installed it in.

## Plugins in this repo

### ps-factory plugin

Runs coding work as an agent team on Orca or Herdr: one Orchestrator per project, a Lead per Story, a Dev per Slice and a QA sub-agent per review round, with Story Branches and small Slice pull requests.

| Command | What it does |
| ---- | --- |
| `/ps-factory:init` | Sets up a project once: Project Policy, state folder, Orca repo. |
| `/ps-factory:run` | Starts the Orchestrator in the project's main checkout. Describe the work and it routes it to Stories. |

Install: `/plugin install ps-factory@pingsunn-skills`. The plugin brings its own SessionStart hook that restores state after `/clear`, compaction or resume. If you installed ps-factory before with `npx skills`, run `/ps-factory:init` once: it removes the old hook from `~/.claude/settings.json`.

### ps-figcraft plugin

Three commands that turn comments in a FigCraft file into work. A comment counts when it starts with `!fix`.

| Command | What it does |
| ---- | --- |
| `/ps-figcraft:fix` | Fixes the design in FigCraft from open `!fix` threads and replies with what changed. Asks before touching a variable or component used elsewhere. Leaves resolving to you. |
| `/ps-figcraft:code` | Makes the code match the fixed threads on a new branch and stops at the commit. |
| `/ps-figcraft:to-pr` | Opens a pull request with before and after screenshots of the real pages. |

Install: `/plugin marketplace add PingSunn/skills`, then `/plugin install ps-figcraft@pingsunn-skills`. FigCraft must run with `--control 41871` and its MCP server attached (`figcraft-cli mcp --attach 41871`).

### ps-factory quick start

Install the plugin, open a Claude Code chat in your project's main checkout, run `/ps-factory:init` once, then `/ps-factory:run` and describe the work.

### Agent Tree

An example run with a made-up Story: add a checkout flow to a bookshop app. The owner talks only to the Orchestrator. The Lead owns the Story and its Story Branch, runs a Dev per Slice and spawns a fresh QA sub-agent for every review round. Only the whole-Story QA is a separate agent.

```text
Owner
└── Orchestrator                      one per project, only role that talks to the owner
    └── Lead: bookshop-checkout       owns the Story, Story Branch feat/bookshop-checkout
        ├── Dev S1  cart totals                           own workspace, Slice PR
        │   └── QA sub-agent          round 1: pass
        ├── Dev S2  coupon codes
        │   └── QA sub-agent          round 1: pass
        ├── Dev S3  payment retries
        │   ├── QA sub-agent          round 1: fail
        │   └── QA sub-agent          round 2: pass (fresh agent, previous findings in its brief)
        ├── Dev S4  order confirmation email
        │   └── QA sub-agent          round 1: pass
        ├── Dev S5  fix for the Story QA finding (coupon rounding)
        │   └── QA sub-agent          round 1: pass
        └── Story QA                  separate agent on the Story PR, rerun after S5
```

How the work flowed:

1. The Orchestrator routes the Story to a Lead. The Lead cuts the Story Branch and splits the work into Slices.
2. Each Slice: the Dev builds it and sends the Lead a `review-request`. The Lead spawns a fresh QA sub-agent, gets a `verdict` back as its result, and forwards a `fail` to the Dev. That is the Fix Loop. When QA passes, the Lead sends the Orchestrator an `awaiting-merge` message with the Slice PR, the verdict and the CI state.
3. The Orchestrator merges a Slice PR into the Story Branch with a merge commit once CI and e2e are green, then replies to the Lead. It never merges into the Target Branch without the owner.
4. When every Slice is in, the Lead opens one Story PR from the Story Branch into the Target Branch and starts the Story QA. A finding there becomes one more Slice (S5 here), and the Story QA runs again.
5. The Lead sends `story-ready`, and the Orchestrator tells the owner. The owner reviews the one Story PR and merges it.

When something outside a Slice breaks (say a CI job fails on every later Slice PR because of a stale cache on the runner), the Lead fixes it in its own small PR into the Story Branch, the Orchestrator merges it first, and the Slice branches pick it up before they ask for a merge.

## Updating

Edit in this clone, bump `version` in the plugin's `.claude-plugin/plugin.json`, push, then on each machine:

```text
/plugin marketplace update pingsunn-skills
```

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
