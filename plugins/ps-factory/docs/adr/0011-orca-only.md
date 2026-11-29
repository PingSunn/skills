# Orca only

Context: the owner no longer drives the factory through Herdr. Every change to the factory had to be written twice, the Herdr file was never tested, and its one-column pane layout does not work with many open Stories.

Decision: the factory runs on Orca only; `reference/runtime-herdr.md` is gone. The rules stay separate from the runtime commands ([ADR 0003](0003-factory-rules-over-runtime-commands.md)), so another runtime can come back as one new runtime file.
