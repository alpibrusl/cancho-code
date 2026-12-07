# cancho-code: what Forge is told of this product

Status: draft. Started by `forge product init` (cancho-forge `docs/product-folder.md` section 6). Nothing here is
confirmed by the board, and Forge acts on no product whose status is draft.

## What it is for

- Changing a repository's Cancho code on request: it selects the code a request names, patches it, and refuses a change that fails the project's own build and tests (from #122, #125, #141)
- Turning a brief into a verified build, one unit at a time, with each attempt checked by the cancho compiler and its own examples (from `README.md`) — README only; the README is 82 code commits behind
- Recording every run in a journal and a read-only board, so a person can see each unit's story (from `README.md`) — README only; the README is 82 code commits behind

## Whom it serves first

- Developers who want a verdict from an AI coding assistant rather than a transcript to read (from `README.md`) — README only; the README is 82 code commits behind
- Developers who run Cancho code changes through a weaker model, whose answers the tool puts into its own form (from #133)
- Developers who work with a model through Claude or a local model through Ollama and choose it on each run (from `README.md`) — README only; the README is 82 code commits behind

## What it will not do

- Reach the network from its build, plan, tree, lessons or board steps; only the agent and provider steps reach a model host (from `authority`)
- Touch signals or foreign code in any of its steps (from `authority`)
- Choose a model for you: the provider and the model are named on every run, with no default (from `README.md`) — README only; the README is 82 code commits behind

## Intents, in order (draft)

1. Make the acceptance check run the compiler with the HOME and CANCHO_CACHE it needs, so units are no longer all refused (from #131)
2. Limit the native agent's net_out to the model host alone, not any host (from #104, `authority`)
3. Speak the 2026-07-28 MCP revision alongside 2025-11-25 for clients that use it (from #115)
4. Add resume tools for stuck runs: retry all stuck units, a per-retry model, and a stuck list with commands (from #80)
5. Measure the builds against independent audits, as the evaluation in #9 asks (from #9, `README.md`)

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
