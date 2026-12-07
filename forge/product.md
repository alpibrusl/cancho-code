# cancho-code: what Forge is told of this product

Status: draft. Started by `forge product init` (cancho-forge `docs/product-folder.md` section 6). Nothing here is
confirmed by the board, and Forge acts on no product whose status is draft.

## What it is for

- Turns a plain-language brief into a plan of small units, builds each unit, and reports a verdict that the cancho compiler and the task's own examples decide (from `README.md`, #5)
- Keeps a journal of every prompt, reply, compiler refusal and diff, and shows the units in a read-only board (from `README.md`, #5)
- Stops a stuck run by attempt ceilings and a same-refusal rule, so it does not spend money without end (from `README.md`) — README only; the README is 82 code commits behind

## Whom it serves first

- Developers writing programs in cancho who want a built result with a verdict they can check, not a transcript to read (from `README.md`, #8)
- People who run a local model through Ollama with no API key, as well as people who use a Claude key (from `README.md`) — README only; the README is 82 code commits behind
- Coding agents that follow the Claude Code skill, which lets them install, build, read the outcome and continue a stuck unit (from `README.md`) — README only; the README is 82 code commits behind

## What it will not do

- Mark a task done on the model's word: "done" is only what the compiler and the task's examples confirm (from `README.md`) — README only; the README is 82 code commits behind
- Pick a model for you: the provider and the model are chosen every time, with no default (from `README.md`) — README only; the README is 82 code commits behind
- Let the board touch the network: it reads runs and never reaches out, and it holds no signal or foreign-code authority (from `authority`)
- Give the build or the MCP server authority over the network, signals or foreign code (from `authority`)

## Intents, in order (draft)

1. Fix the acceptance check so it passes HOME and CANCHO_CACHE to the compiler, since today every unit is refused (from #131)
2. Narrow the native agent's net_out authority to the model host alone, because it is unbounded now (from #104, `authority`)
3. Stop a model from rewriting files it was told not to touch, which the checker cannot see today (from #21)
4. Add a verification layer after the units verify: brief-example acceptance, an independent tester, property checks and a review report (from #78, #77)
5. Let a project span several module files, so a plan unit names the file it belongs to (from #75)

## Facts

Derived by the program from the repository's own files; each says where it came from.

- README.md: last changed at `ac40825` (2026-10-16); 82 commits after it touch code, outside `docs/` and `*.md`, merges not counted
  (from the operator's `git log`, cancho-forge `spike/product-init/run.sh`). A drafted line only the README says is marked so.
- The effects of each program (`cancho authority`) were handed to the question; a line naming `authority` comes from
  that report, which the pull request that started this folder quotes.
- Compiler pin: `d44389e2badad0cff5cb3b25b027f01e296b5f38` (from `.cancho-rev`).
- What CI runs, from `.github/workflows/ci.yml`:
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh ``
    - `` CANCHO=$HOME/cancho-bin/cancho CANCHO_PACKAGES=$HOME/cancho-bin/packages scripts/check-authority.sh --agent ``
    - `` CANCHO=$HOME/cancho-bin/cancho CANCHO_PACKAGES=$HOME/cancho-bin/packages scripts/check-authority.sh --provider ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --plan ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --tree ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --project ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --board ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --build ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --mcp ``
    - `` CANCHO=$HOME/cancho-bin/cancho scripts/check-authority.sh --lessons ``
    - `` export CANCHO=$HOME/cancho-bin/cancho CANCHO_PACKAGES=$HOME/cancho-bin/packages ``
    - `` scripts/check-authority.sh --prove ``
    - `` scripts/check-authority.sh --provider --prove ``
    - `` scripts/check-authority.sh --plan --prove ``
    - `` scripts/check-authority.sh --tree --prove ``
    - `` scripts/check-authority.sh --project --prove ``
    - `` scripts/check-authority.sh --board --prove ``
    - `` scripts/check-authority.sh --build --prove ``
    - `` scripts/check-authority.sh --mcp --prove ``
    - `` scripts/check-authority.sh --lessons --prove ``
    - `` $HOME/cancho-bin/cancho test tests/loop_check_test.cho tests/signature_test.cho src/loop_check.cho src/signature.cho --std ``
    - `` export CANCHO=$HOME/cancho-bin/cancho CANCHO_PACKAGES=$HOME/cancho-bin/packages ``
    - `` sh scripts/test-checker.sh ``
    - `` sh scripts/test-snapshot.sh ``
    - `` sh scripts/test-trail.sh ``
    - `` sh scripts/test-agent.sh ``
    - `` sh scripts/test-fix.sh ``
    - `` sh scripts/test-acceptance.sh ``
    - `` sh scripts/test-verdicts.sh ``
    - `` sh scripts/test-plan.sh ``
    - `` sh scripts/test-tree.sh ``
    - `` sh scripts/test-tree.sh --mutants ``
    - `` sh scripts/test-project.sh ``
    - `` sh scripts/test-parallel.sh ``
    - `` sh scripts/test-multi-file.sh ``
    - `` sh scripts/test-board.sh ``
    - `` sh scripts/test-board.sh --mutants ``
    - `` sh scripts/test-lessons.sh ``
    - `` sh scripts/test-lessons.sh --mutants ``
    - `` sh scripts/test-build.sh ``
    - `` sh scripts/test-repo-patch.sh ``
    - `` sh scripts/test-library.sh ``
    - `` sh scripts/test-profile.sh ``
    - `` sh scripts/test-journal.sh ``
    - `` sh scripts/test-eval.sh ``
    - `` sh scripts/test-page.sh ``
    - `` sh scripts/test-briefs.sh ``
    - `` sh scripts/test-skill.sh ``
    - `` sh scripts/test-reference-ports.sh ``
    - `` sh scripts/test-driver.sh ``
    - `` sh scripts/test-provider.sh ``
    - `` sh scripts/test-native.sh ``
    - `` sh scripts/test-anthropic-wire.sh ``
    - `` sh scripts/test-reply.sh ``
    - `` sh scripts/test-prompt.sh ``
    - `` sh scripts/test-metrics.sh ``
    - `` sh scripts/test-m8-report.sh ``
    - `` sh scripts/test-cases.sh ``
    - `` sh scripts/test-review.sh ``
    - `` sh scripts/test-splice.sh ``
- Siblings ([`siblings.tsv`](siblings.tsv)), each line and the file that gave it (a sibling's file is named within
  that sibling's repository):
    - cancho needs from .cancho-rev
    - cancho-gpu feeds from cancho-gpu: tests/m8.py
    - cancho-www feeds from cancho-www: scripts/github_about.sh
    - cancho-forge beside from rule 4 (Forge works beside every product)
