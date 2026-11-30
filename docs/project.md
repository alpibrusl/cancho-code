# The project driver

docs/parity.md P5. `fix` drives one issue against one file. A **project** is a plan (docs/plan.md) built unit by unit: the next unit whose dependencies are done, each verified by its own examples, everything that had verified re-checked after every unit, a killed run resumable. lex-code's `lex issue next` / `--project` is the model.

```
project <checker> <plan.json> <workdir> <agent-command> [attempts [agent-seconds [acceptance-command [lib-files]]]]
```

```
project <checker> <plan.json> <workdir> <agent-command> [attempts [agent-seconds [acceptance-command [lib-files]]]] [--retry <unit> [--hint "<text>"]] [--patch <unit> <file>]
```

`--jobs N` (1 to 64, default 1) builds up to N units whose dependencies are verified at the same time, each in a workspace of its own, and `--settle MS` (default 300) is how long units that end together are collected to be integrated in plan order; everything about it is in [parallel.md](parallel.md), and `--jobs 1` is exactly what is described on this page. `--retry` and `--patch` continue a unit that is stuck (or any unit) instead of starting the whole plan over; this is where they live, and [build.md](build.md#continuing-a-stuck-unit) shows them from the person's side. The inputs are the plan and `state.txt`:

- `--retry get --hint "compare with buffer.bytes(k)"`: `get` goes back to not verified and is built again with an agent task that carries `HINT: compare with buffer.bytes(k)` (one `HINT:` line per line of the hint, after `NOTE:`). Its budgets start fresh; its trail goes on from the earlier attempts (the unit's records are put back as `project.cho.trail.jsonl`, and the new attempts are numbered after them). Only `get` and the units that depend on it, directly or not, are worked on in this run; after `get` verifies the sweep checks everything else that verified, and what broke is rebuilt with its `NOTE`. Every other unit that is not verified stays as it is and is not mentioned.
- `--patch get get.cho`: `get.cho` is read like a model's patch reply (`src/splice.cho`), spliced into `project.cho`, and `driver.run_issue_journal` runs ONE attempt whose "agent" is `cp` of the spliced file over `project.cho`: the same checker, the same acceptance command for the unit, the same trail and journal record, no model. Not verified: `project.cho` goes back to `project.cho.before`, nothing else is built, `[PROJECT_VERDICT] stuck`. Verified: as any unit, then the units waiting for it.

Usage errors (exit 2, nothing written, nothing asked of the agent): a unit the plan does not have, an empty `--hint`, `--hint` without `--retry`, `--retry` with `--patch`, a patch file that cannot be read or is empty.

`checker` and `workdir` are absolute paths (a relative checker is exit 2: the first implementation died with SIGILL on one); `workdir` must exist. The agent command is the same shell command `fix` takes: it is run with the project file appended as its last argument and reads `<project.cho>.task` to learn what to write (scripts/cancho-agent.sh does). `attempts` is the ceiling per unit (default 4), `agent-seconds` the cap on one agent turn (default 30). `acceptance-command` and `lib-files` are for a plan with an `integration` unit (below); they are the `fix` hook's and extra files' counterparts.

## Layout (flat: a program cannot make directories)

| file in `workdir` | what |
|---|---|
| `project.cho` | `edition 7;` and the units' functions. The file the agent edits for a unit that names no other file. Created (`edition 7;`) when absent. |
| `<file>` (`tokens.cho`, ...) | a plan with `files` (docs/multi-file.md): one file per entry, written from the plan's `module` and `imports` when absent; the file a unit with that `file` edits. Its sidecars are named after it (`tokens.cho.task`, `.trail.jsonl`, `.before`, `.agent.err`, `.agent.log`, `.snap<N>.cho`, `.call/`) as `project.cho`'s are |
| `main.cho` | a fixed `main` that releases every capability; written by the driver each run. `cancho test` supplies its own `main`, so the program's `main` lives apart from the functions. |
| `project.cho.task` | the unit being built: written before each unit (with `HINT:` lines when the unit was re-opened with `--hint`) |
| `tests-<id>.cho` | the unit's examples as tests, written before each unit |
| `legend-<id>.txt` | test name and example text, one per line |
| `state.txt` | one line `verified <id>` per verified unit, rewritten whole after every change: what a resumed run keeps |
| `trail-<id>.jsonl` | the unit's trail (the P0 record), copied after the unit **whatever its outcome**: a unit that failed is the one whose trail is wanted |
| `agent-<id>.log` | the **agent's standard error**, kept per unit and per attempt, copied after the unit whatever its outcome (a provider error that ended a unit has its cause here). The driver runs the unit agent with its standard error sent to `project.cho.agent.err`; after every turn (a turn that exited, timed out, was killed, or could not be run) it appends to `project.cho.agent.log` a header `=== attempt N: exit CODE after M ms` (or `timed out`, `too much output`, `killed by signal S`, `could not be run`) and the last 4096 bytes of what the turn wrote (`[earlier output cut]` when it wrote more, `[no standard error]` when nothing); the file stops growing at 60000 bytes. `N` counts the agent's turns in this unit from 1. A unit that did not verify is also named on the console and in `run.log`: `[AGENT_LOG]<TAB><id><TAB>agent-<id>.log` |
| `project.cho.before` | `project.cho` as it was before the unit was built; a unit that fails (not one that is merely unavailable) puts it back, so the units that do not depend on it still build on a file without the failed unit's leftovers |
| `project.cho.feedback`, `.acceptance`, `.trail.jsonl`, `.agent.err`, `.agent.log`, `project.cho.snap<N>.cho`... | what `fix`'s loop writes beside its file (the loop is reused: `driver.run_issue`) |

The run's story is also kept in `journal/` (`events.jsonl` and `blobs/`: every attempt's prompt, reply, code, the compiler's whole refusal, the acceptance output and the diff against the attempt before; [journal.md](journal.md)); the files above are as they were.

Files without a `module` header share one namespace when compiled together, so the tests call the functions unqualified. A plan with files ([multi-file.md](multi-file.md)) has one more kind: the tests of a unit of a module file start `edition 7;`, `module <name>;`, `import std.test;`, so they are in that module and are run on the module files without `project.cho` (every file, with `project.cho`, for a unit of `project.cho`); the checker and the final gate compile every file of the plan.

## The task file

```
UNIT: <id>
FUNCTION: <name>
SIGNATURE: <signature, as in the plan>
DESCRIPTION: <the unit's description, decoded; only when the plan has one>
FILE: <file>, MODULE: <module>, the file's imports, the public items of the files it imports, the files it does not: only for a plan with files (docs/multi-file.md)
EXAMPLES:
<one example per line, as in the plan>
INSTRUCTIONS: Add this function to project.cho, keeping every other function as it is. The file has no main. Do not write tests or examples of your own: the examples above are run for you.
NOTE: <only after a regression: which unit broke, with the failing test output>
HINT: <only when the person re-opened the unit with --hint: their words, one line per line>
```

## The tests

An example `CALL == EXPECTED` becomes `pub fn test_<sid>_<k>() -> [] int { test.assert(CALL == EXPECTED); return 0; }` in `tests-<id>.cho` (which starts `edition 7;` and `import std.test;`); `<sid>` is the unit id with every character that is not a letter, digit or `_` turned into `_`. `==` compares scalars (int, bool, and a field read such as `f(1).ok`). The compiler has no `==` on enums, so the one enum an example may name is an `Option`: `CALL == option.Option::Some(X)` becomes a `match` on the call comparing `X`, and `CALL == option.Option::None` a `match` that expects `None`. The tests file does not `import std.option;` (files compiled together share their imports, and the project file must import it for the unit's signature to exist). A test file that does not build is the unit's failure, with the compiler's message in the feedback.

A unit's **acceptance command** (the `fix` hook, docs: acceptance) is:
`<checker> test --std <workdir>/project.cho <workdir>/tests-<id>.cho || { cat <workdir>/legend-<id>.txt; exit 1; } #`

The loop's **check command** is `<checker> check --std --output json <workdir>/project.cho <workdir>/main.cho`.

A unit that carries `tests` (docs/plan.md) uses them instead: each is decoded and appended verbatim to `tests-<id>.cho`, the examples are not turned into tests, and the legend only says the tests are the unit's own. The author is then responsible for unique test names and for what the file imports: the tests file already has `import std.test;`, and must not import what `project.cho` imports (files compiled together share their imports), so `std.result`, `std.buffer`, `std.bytes` are named by `project.cho` and used here as `result.`, `buffer.`, `bytes.`.

## The loop

1. `plancheck` the plan (src/plan.cho, in process). Invalid: print its `[PLAN_ERROR]` lines and `[PLAN]<TAB>invalid`, then `[PROJECT_VERDICT]<TAB>no_plan`, exit 3. Valid: `[PLAN]<TAB>valid`.
2. Write `main.cho`; create `project.cho` if absent; read `state.txt` (a missing file is empty).
3. **Re-verify what the state says is verified**: for each such unit, run its acceptance command. Holds: `[UNIT]<TAB><id><TAB>kept`. Fails: it is dropped from the state (`[UNIT]<TAB><id><TAB>regressed`) and goes back on the board.
4. **Next unit**: the first unit in file order that is not verified, not failed, and whose dependencies are all verified. None left: go to 6.
5. Build it: write the task and the tests, print `[UNIT]<TAB><id><TAB>building`, run `driver.run_issue` on `project.cho` with the check command, the acceptance command, `attempts`, K=2 and `agent-seconds`. Then:
   - Verified: add to the state (rewrite `state.txt`), print `[UNIT]<TAB><id><TAB>verified`, copy the trail to `trail-<id>.jsonl`, then **sweep**: run the acceptance command of every OTHER verified unit. One that fails is dropped from the state, printed `[UNIT]<TAB><sid><TAB>regressed`, and its next task carries a `NOTE:` naming the unit that broke it and the failing output. Back to 4.
   - Failed (signature, ceiling, defect): mark it failed for this run, print `[UNIT]<TAB><id><TAB>failed`. Back to 4: units that do not depend on it are still built. An agent that gave up (below) ends here too, and a line `[UNIT_WHY]<TAB><id><TAB>agent:gave-up:<why>` says so (console and `run.log`), next to the `[AGENT_LOG]` line.
   - Unavailable (the agent or the checker is away): print `[UNIT]<TAB><id><TAB>unavailable`, stop at once with `[PROJECT_VERDICT]<TAB>provider_error`, exit 4. The state keeps what verified.
6. Units never reached because a dependency failed are printed `[UNIT]<TAB><id><TAB>skipped`. If any unit failed or was skipped: `[PROJECT_VERDICT]<TAB>stuck`, exit 1. Otherwise the **final gate**: check `project.cho` + `main.cho`, and run every unit's tests, one `cancho test` per tests file (each starts `import std.test;`, and two such files in one run are refused: `test is already bound to another import`). Holds: `[PROJECT_VERDICT]<TAB>done`, exit 0. Fails: `[PROJECT_VERDICT]<TAB>gate_failed`, exit 1.

Usage errors (fewer than 4 arguments, `workdir` or the plan file unreadable): exit 2.

## The agent's exit codes

The driver (`src/driver.cho`, shared by `fix`, `project` and `build`) reads how a unit's agent turn ended. A unit's agent that could not do its job and a unit's agent that did its job badly are different things, and the run must not call the second a provider error: `ini`'s unit `parse` had three samples cut off by the output bound, the agent exited 1 after 223 s while the API was fine, and the whole run ended `provider_error`, a verdict that says "wait and rerun" about a unit that needed a different approach.

| agent turn | meaning | the unit | trail decision / signature |
|---|---|---|---|
| exit **0** | the agent wrote a file; the checker is the oracle | checked, as ever | `retry`, `verified`, ... |
| exit **10** | **gave up, cut off**: the agent reached the model, and every sample was cut off by the output bound | the unit failed this attempt | `retry`/`signature`/`ceiling`, outcome `gave_up`, signature `agent:gave-up:cut-off` |
| exit **11** | **gave up, no program**: it reached the model, and no sample held a program (prose only, reasoning, no code) | the unit failed this attempt | signature `agent:gave-up:no-program` |
| exit **12** | **gave up, splice**: it reached the model, and the patch it returned could not be spliced into the file (`--output patch`) | the unit failed this attempt | signature `agent:gave-up:splice` |
| exit **13** | **gave up, no edition line**: it reached the model, and a sample held code (a line starting `fn `, `pub fn `, `struct `, `enum ` or `import std.`) but no `edition N;` line, and that code could not be spliced into the file as a patch (a sample that can be is written, [weak-models.md](weak-models.md) 3.1; what counts as verified is not relaxed) | the unit failed this attempt; the **next turn's feedback ends with** "your last reply had code in it but no `edition N;` line, so it was not read as a program ..." (through the `.acceptance` file, which the driver appends to `.feedback`) | signature `agent:gave-up:no-edition` |
| **any other** exit (1, 2, 3, 4, 127, ...), a timeout, a signal, too much output, could not be run | the agent is away or broken: no network, a non-2xx or auth failure after its own retries, a crash, a missing tool, a usage error, or a third-party agent that only knows "non-zero = failed" | `unavailable agent`: the run stops, `provider_error`, exit 4, the attempts are kept | `agent_exit` / `agent_timeout` / `agent_output` / `agent_signal` / `agent_failed` |

**Only a documented code means "gave up".** A plain non-zero exit keeps the meaning it always had (the agent is unavailable), so a stand-in agent, a script or someone else's agent command changes nothing; `cancho-agent` is the only one that exits 10, 11, 12 or 13, and it never exits them for an unreachable host, a TLS failure or an HTTP error (those stay exit 1). A turn that gave up leaves the file as it was, counts as an attempt, and is judged by the same rules as a refusal: the attempt ceiling (default 4) and the same-signature stop (two turns in a row with the same signature end the unit `failed`, so the unit is `stuck`, verdict `stuck`, exit 1). A different reason each turn (cut off, then no program) goes on until the ceiling. In the journal ([journal.md](journal.md)) the attempt's outcome keeps its name `agent_failed`, now with the `signature` and the agent's `exit`; in `run.log` the unit's end is `failed` and `[UNIT_WHY]` names the signature. The agent's own standard error (`agent-<id>.log`) says which samples and why.

`cancho-agent` exits (edit mode, the unit's agent): 0 the file was written; 10, 11, 12, 13 above, after its rounds (three samples) were all used; 1 the model could not be reached, answered with an HTTP error (rejected key, rate limit, overload, ...), or the key/roots/primer/project file could not be read; 2 the command line was wrong (nothing was read or sent). In `--mode plan` the exits are 0 (a plan passed the check and was written), 3 (`unclear` / `too_big`: `<out>.questions.json`), 2 (usage) and 1 for everything else, including the rounds used up on rejected plans; the build treats any non-zero plan exit as `plan_failed`, so the gave-up codes are not used there.

## Services: the integration unit

A service (docs/parity.md P7) is not built from one function, but its logic is: the briefs in `eval/services/<name>/brief.txt` name the pure functions (parsing, validation, state transitions) and the application only wires them to the fixed skeleton (`eval/services/skeleton/main.cho`: the server loop and `main`). The blocker for decomposing it was that unit tests need `cancho test`, which supplies its own `main`, and the skeleton has one. The smallest change that removes it:

- **Pure units are ordinary units.** Their logic is pure, so `cancho test project.cho tests-<id>.cho` needs no skeleton. What they need is the project file to import what it uses: `project.cho` of a service starts with the imports the skeleton would have made (`eval/services/bare.sh --header <reference>`: the skeleton's own import lines, plus the reference's std.hmac / std.utf8), and the whole service is built with `eval/services/skeleton/main_bare.cho`, which is `main.cho` without its import lines (files compiled together share their imports, and an import twice is an error; `scripts/test-services.sh` pins that the bare file is `main.cho` minus its imports).
- **The last unit is the application**, named by the plan's `integration` field (docs/plan.md). It has no examples and no tests file. Its acceptance command is the one given as the 7th argument (`python3 eval/service_run.py accept --bare <service>`: build with the skeleton, start the service, replay the scenarios); the driver appends `project.cho` to it. The loop is `driver.run_issue` as for any unit, so a failing scenario is the feedback of the next attempt (the scenario output is in `project.cho.feedback`, cut to the 4096 bytes the driver reads: `service_run.py accept` keeps the head, which names the first failures, and the result line), and the unit fails at the attempt ceiling or the same-signature stop like any other. The task of this unit has no `EXAMPLES:`; its `INSTRUCTIONS:` say to add the application wired from the existing functions, that the scenarios are run on the whole service, and that an earlier function may be corrected if a scenario shows it wrong (the sweep then re-runs every earlier unit's tests, and a unit that broke is rebuilt with a NOTE).
- **`lib-files`** (8th argument, space separated) are source files every compile gets beside the project: the `http-server` package (`project.cho` imports `http.server` through the skeleton's import list). They are added to the check command, to every unit's tests and to the final gate.
- The integration unit's check command is the normal one (`project.cho` + the driver's `main.cho` + the libs): it type-checks the application without the skeleton, and the acceptance command builds the real service (a build error is the first line of its output, which becomes the signature).
- The acceptance of the integration unit may take minutes (a build, a server, scenarios that sleep): 300 seconds per run instead of 60.
- **The final gate** checks `project.cho` + `main.cho` + libs, runs every non-integration unit's tests, then runs the acceptance command once more. After a resume the integration unit is re-verified by the acceptance command like the others.
- A plan with an `integration` unit and no acceptance command is a usage error (`project: the plan names an integration unit and no acceptance command was given`, exit 2, nothing asked of the agent).
- `eval/services/<name>/plan.json` is the hand plan of each service; `pieces.txt` says which top-level items of the reference application belong to which unit; `scripts/test-service-plans.sh` builds each plan with a stand-in agent (`eval/services/standin.sh`) that appends those pieces, then grades the finished project with the hidden attack. `eval/run_service_plan.py` runs the real pipeline (driver + `cancho-agent --output patch`) and grades with the attack.

Gate: `scripts/test-project.sh` case `service` (a stand-in service in `tests/project/service/`: lib file used by a pure unit, a fixed `main`, an acceptance script that builds and runs; happy path, a rerun that keeps both units, a failing scenario whose output reaches the agent and is retried, a never-satisfied application that ends `stuck` with the pure unit still verified, and the usage error).

## Two facts the first implementation and the gate turned up

- **The acceptance signature is the informative line, not the first.** On macOS the linker prints a warning before every test run, with a temp directory in its text; as the first line it made every attempt's signature different, and a unit whose agent was always wrong ran to its ceiling instead of stopping at the second identical failure. `src/acceptance.cho` now picks the first line that says `FAILED` or `error`, else the first that is not `ld:` noise (`scripts/test-acceptance.sh`, case `noise`).
- **An example's `==` compares scalars.** A result that is an enum or a record needs a field read; a test file that does not build is the unit's failure, with the compiler's message in the feedback.

- **The acceptance and the agent get a `PATH`.** `exec_spawn`'s environment is exactly what the parent passes, so both are spawned with `PATH=/usr/local/bin:/usr/bin:/bin`. Without it, `cancho test` inside the acceptance failed on Linux (`cc: fatal error: '-fuse-linker-plugin', but liblto_plugin.so not found`): found by CI, reproduced in a Linux container.

## What it does not do

No whole-run turn budget (design section 4; each unit has its ceiling), no parallel units unless asked (`--jobs N`, below and [parallel.md](parallel.md): by default one unit at a time), no unit reordering by cost, no repair round for failures that exist only when units share a file (P8), no hardening or acceptance scenarios for services (P6, P7), no report (P9). A regressed unit is rebuilt like any other, and a regression that two units keep causing each other runs until the per-unit ceilings stop it: each rebuild is a new `run_issue` with a fresh ceiling, so the loop stops after at most `3 x units` rebuilds of one unit (a guard, then `stuck`).
