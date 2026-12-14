---
name: review
description: Review the Inbox of the user's ps-wiki - go through the Drafts that Capture proposed and approve, edit or reject each one. Promotes approved Drafts into their target Pages.
disable-model-invocation: true
---

# /ps-wiki:review

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`. Read `<wiki>/SCHEMA.md` first (frontmatter, Agent rules, Inbox and Drafts, Supersede, `log.md` format); it wins over this file.

1. List `<wiki>/inbox/*.md`. If there are none, say so and stop. Read every Draft: `kind`, `target`, the proposed text, and the `> evidence:` quote. Group them by `target` page and go through one group at a time. Before asking, spot Drafts that duplicate each other (same target and same or near-same text) or whose text is already on the target page, for example after a Capture cursor reset; show them together and offer to reject them in one go.
2. For each Draft, show kind, target, proposed text and evidence, then ask with AskUserQuestion: **approve**, **edit** or **reject**.
   - **Approve**: Promote it (step 3), then delete the Draft file.
   - **Edit**: let the user give the changed text (ask for it, or take it from their "Other" answer), then Promote the edited text and delete the Draft.
   - **Reject**: delete the Draft file. Nothing else changes.
   - A Draft the user does not answer stays in `inbox/` untouched.
3. **Promote** by the rules of the `log` skill:
   - Update the target page, or create it if it does not exist (valid frontmatter per SCHEMA; add the new page to `<wiki>/index.md`). Bump `updated` on every page you edit.
   - An `agent-rule` Draft becomes one bullet in the `## Agent rules` section of the project page; create the section if missing. Keep the section under 40 lines.
   - A fact that replaces an older one does not delete it: Supersede the old fact as SCHEMA says and keep it: a whole page gets `status: superseded` and `superseded_by`; a single fact inside a page is struck through with `(superseded YYYY-MM-DD by [new](link))`.
   - A conflict that is not a clean replacement gets a `> [!WARNING]` alert on the page, as SCHEMA says.
   - Never edit `wiki/preferences.md` without the user's explicit OK for that Draft.
   - Append one `<wiki>/log.md` entry per Promoted Draft (newest at the bottom, never rewrite old entries).
4. Never run `git commit` or `git push` in the wiki; the hooks sync it.
5. End with one line: `promoted N, rejected N, left N`.
