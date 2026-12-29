# Keep the Story Branch on the Target, and open the Story pull request as a draft

Amended by [ADR 0016](0016-two-levels-story-lead.md): the Story Lead merges the Target Branch before it asks for review and when a conflict appears, and there is no early draft.

Context: with no limit on open Stories, the Target Branch moves more often while a Story is open, and the owner wants to follow a Story's progress in one place.

Decision: after any Story pull request merges into the Target Branch, the Orchestrator tells every other open Manager, which merges the Target Branch into its Story Branch; each Manager does it once more before its Story QA. A conflict is fixed in the Manager's own small pull request into the Story Branch. The Manager opens the Story pull request as a draft when it sets up the Story and marks it ready only after the Story QA passes. Slice pull requests still merge only with the owner unless the Project Policy says otherwise: they exist so the owner can review each Slice.

## Considered options

- **Sync only before the Story pull request:** rejected; conflicts pile up and land at the end of the Story.
- **Open the Story pull request when every Slice is in:** rejected; the owner wants to see progress, and a draft costs no CI when the project's CI skips drafts ([ADR 0007](0007-draft-slice-prs.md)).
