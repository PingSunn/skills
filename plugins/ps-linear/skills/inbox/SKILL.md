---
name: inbox
description: Triage the owner's Linear inbox (notifications). Use when the owner says "อ่าน inbox linear", "เช็ค inbox", "มีใครเรียกไหม", or asks what is new or waiting on them in Linear.
---

# Linear inbox

Triage turns the inbox into a short list the owner can act on: what each new item asks, what is already true in the code, and the answer you propose.

## Steps

1. **Fetch.** Call `get_notifications` from the Linear MCP server. Keep paging only while items are newer than the last triage in this conversation, or from the last 24 hours on a fresh session.
2. **Pick the live items.** Live = unread, or newer than the last triage, or a mention or reply that has no answer from the owner yet. Status changes and document edits are live only when they unblock or change something the owner is running. Done when every fetched item is either live or set aside.
3. **Read each live item whole.** The subtitle is truncated: open the thread with `list_comments` on its issue, and read the parent card when the item is a sub-card. Note who asked, what exactly they ask, and which card, PR or branch it touches.
4. **Ground it.** For every claim the answer depends on (an endpoint's fields, a role's permissions, whether a branch already has a module, a PR's state), check the code with `git grep` / `git show origin/<branch>:<path>` or `gh pr view`. Done when each proposed answer cites what you checked. When an item asks for a product rule only PM can settle, say so instead of guessing.
5. **Report in the owner's language**, one block per live item, newest first:
   - card id in backticks, linked; who asked
   - the ask in one line
   - what is already true (from step 4)
   - proposed action or answer, with A/B options when it needs a decision and your recommendation marked
   End with the items set aside, in one line, and the decisions you need from the owner.
6. **Wait for the owner** before replying on Linear, opening work or asking PM. Once they decide, reply on the card in the team's casual tone, record the decision where the project keeps decisions, and route the work.
