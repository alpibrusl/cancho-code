# cancho-code: what Forge is told of this product

Status: draft. Started by `forge product init` (cancho-forge `docs/product-folder.md` section 6). Nothing here is
confirmed by the board, and Forge acts on no product whose status is draft.

## What it is for

- Turning a plain-language brief into a plan of small units, each built and checked on its own, so a run ends in a verdict rather than a transcript (from #2, `README.md`)
- Changing an existing cancho repository in place, with the change selected from the repository and checked by its own build and tests (from #122, #121, #127)
- Showing the model only the code a request names, narrowed until it fits, so a repository too large to show whole can still be changed (from #128, #129, #141)
- Keeping a journal and a read-only board for every run, so each unit's history can be read (from #5, `README.md`)

## Whom it serves first

- Developers who write in cancho and run cancho-code from a terminal with their own Claude key or a local model through Ollama (from #8, `README.md`)
- Coding agents that drive it through the Claude Code skill or the MCP server (from #115, `README.md`)

## What it will not do

- Only the model provider and the native agent hold network output; the build, plan, board, lessons, project, tree and MCP programs never touch the network (from `authority`)
- No default model: the user chooses the provider and the model on every run (from `README.md`) — README only; the README is 83 code commits behind
- No "done" on the model's word: a task is done only when the compiler and the task's own examples say so (from #2, `README.md`)

## Intents, in order (draft)

1. Fix the acceptance check, which runs the compiler without HOME or CANCHO_CACHE and so refuses every unit (from #131)
2. Let cancho-code build its own programs with `build --repo` through a `cancho.toml` for them (from #151, #121)
3. Let a change delete or move a whole file, not only edit its contents (from #150)
4. Show that a change's tests catch a wrong implementation by mutating the new code (from #149, #138)
5. Serve the 2026-07-28 MCP revision alongside 2025-11-25, so clients without a handshake can connect (from #115, #84)

## Facts

Derived by the program from the repository's own files; each says where it came from.

- README.md: last changed at `ac40825` (2026-10-16); 83 commits after it touch code, outside `docs/` and `*.md`, merges not counted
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
