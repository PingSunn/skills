# Files live under `.pingsunn-kit/ps-factory/`

Context: the factory kept its Project Policy in `<repo>/.ps-factory/` and its state in `~/.ps-factory/`. More PingSunn plugins will need the same kind of files, and a folder per plugin at the top of the home directory and the repo does not scale. A plain `.pingsunn` folder could be mistaken for the machine's user name.

Decision: every PingSunn plugin keeps its files under one `.pingsunn-kit/<plugin>/` folder: the Project Policy at `<repo>/.pingsunn-kit/ps-factory/policy.md`, the state at `~/.pingsunn-kit/ps-factory/<project>/`. `/ps-factory:init` moves the old paths with the owner's OK; that step is temporary.
