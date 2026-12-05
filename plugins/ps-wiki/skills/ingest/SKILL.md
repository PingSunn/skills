---
name: ingest
description: File an article, URL, document or pasted text into the user's ps-wiki (second brain). Use when the user gives material to remember, says "ingest", "เก็บเข้า brain/wiki", or pastes a link to keep.
---

# /ps-wiki:ingest

The wiki lives at `$PS_WIKI_DIR` (default `~/ps-wiki`). Resolve it with `echo "${PS_WIKI_DIR:-$HOME/ps-wiki}"`.

1. Read `<wiki>/SCHEMA.md`. It owns the layout, frontmatter, link style and the Ingest operation; follow it over anything here.
2. Save the raw copy to `<wiki>/sources/YYYY-MM-DD-slug.md` with `status: unprocessed`. For web pages prefer `defuddle parse <url> --md`; fill `url` and `author`.
3. Read it, then update or create the wiki pages it touches (concepts, people, projects, decisions), with links both ways. Record contradictions as the schema says; never overwrite silently.
4. Set the source to `status: ingested` with the `ingested` date.
5. Update `<wiki>/index.md` and append a `log.md` entry listing every page touched.

Do not run `git commit` or `git push` in the wiki; the ps-wiki hooks sync it. Done when the source is `ingested`, every touched page is in `index.md`, and the log entry is written. Report the pages touched in one short list.
