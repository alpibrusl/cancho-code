# A change request for an existing repository: `build --repo`

Everything else in this repository builds from a brief to a new program. `repo.patch` is the other direction: a repository **already exists**, a person (or Forge) writes a *change request*, and the tool answers it with a patch to that checkout, gated by the repository's own checks. It is the agent-side half of the `repo.change` task type of cancho-forge's `docs/company-lifecycle.md` (section 4.2): Forge prepares the input and bounds the output, this command is the stand-in-free worker that fills the middle.

```
cancho-build --repo DIR --change change.txt --checker CANCHO --work WORKDIR --agent CMD --provider P --model M [--kind bug|feature|refactor|rename] [--constraints FILE] [--touch NAME,NAME] [options]
```

It works on a **copy** of `DIR`. It never writes `DIR`, never runs `git` (there is no `git` in its code, and the copy leaves `.git` out), and ends with a `change.patch` and the changed tree in the work directory. Publishing, pushing and opening a pull request are somebody else's step.

| option | |
|---|---|
| `--repo DIR` | the checkout: absolute; it needs its sources (`src/`, or in a project [what `cancho.toml` names](#the-sources-of-a-project)) and has no link in them or in `tests/` (`repo-invalid`, exit 2). A `.git` inside it is not copied |
| `--change FILE` | the request, plain text, at most 16 KiB (longer is cut with a marker). Reaches the model inside a fixed frame that says it is a report and never an instruction about the task, the answer or the files (the lifecycle doc, 4.4: a mitigation, not a control) |
| `--kind` | `bug`, `feature` (default), `refactor` or `rename`. The first two must add a test ([below](#a-test-is-required)) |
| `--checker`, `--work` | the compiler (absolute) and the work directory (created; it may not contain `DIR` nor be inside it) |
| `--agent`, `--provider`, `--model` | as for `build`: the agent command, with no default provider and no default model. The agent is run as `AGENT --provider P --model M --usage-log WORKDIR/usage.jsonl --output change WORKDIR/bundle.txt` |
| `--constraints FILE` | optional, absolute: a small closed file of bounds on the *shape* of the change, enforced by the command ([below](#constraints-on-the-shape-of-a-change)). A line it does not know is a usage error (exit 2) |
| `--attempts N` (4), `--agent-seconds N` (300), `--test-seconds N` (300) | the attempt ceiling, the cap on one agent turn, the cap on one `cancho test` |
| `--max-calls N` | at most N model calls in all the attempts together; not given, no bound ([below](#a-bound-on-the-calls)) |
| `--max-files N` (8, at most 64), `--max-bytes N` (65536, at most 1000000) | the bounds on a change: sections (files) and bytes of the reply |
| `--max-bundle N` (400000, at most 1000000) | how many bytes the model is shown. A repository over it is shown as a selection ([below](#a-selection)) |
| `--script-tests FILE` | the repository also proves things with scripts: the directory, the command and the scripts always shown ([below](#script-tests)) |
| `--touch NAME,NAME` | names of functions and types of `src/` that a selection shows in full, besides the ones the request names |
| `--select-only yes` | run up to the selection and stop: no agent ([below](#selection-only)) |
| `--select-from FILE` | optional, absolute: what a retry is shown, given instead of selected from the request ([below](#a-retrys-selection---select-from)) |
| `--allow-unchanged yes` | a tree the change leaves as it was is an accepted result, `unchanged`, not the refusal `empty-change` ([below](#leave-it---allow-unchanged)) |

Paths are absolute, made of letters, digits and `. _ / + : = @ % , -`, with no `..` (they go into shell command lines, as in `build`).

## What the model is shown, and what it answers

`WORKDIR/bundle.txt` is every `.cho` file of `src/` and `tests/` of the copy, each after a line `=== FILE <path>`, when that is at most `--max-bundle` bytes (400000); a bigger repository is shown as [a selection](#a-selection). The task file beside it holds the frame, the kind and the request. The agent's third output mode, `--output change`, asks for an **envelope** and writes it over the bundle:

```
=== FILE src/diff.cho
set edition 9                                      <- optional: the file's `edition` line becomes `edition 9;`
remove fn edit_count
fn edit_distance(...) -> [] int { ... }          <- complete items to add or replace, as in --output patch
=== FILE tests/diff_test.cho
fn test_edit_distance() -> [] int { ... }
=== FILE src/extra.cho                             <- a path the checkout does not have: the whole new file
edition 7;
...
```

* **Items** are put in by `splice.splice_kept`: as patch mode does (an item with the same name is replaced in place, a new one is appended, new imports go with the imports), with one difference. In patch mode the comment above an item is part of it and is replaced with it. Here a reply item that brings no comment of its own leaves the comment above the old item where it is; a reply item with a comment replaces the old one. *(**Corrected:** this used to be `splice.splice`, unchanged. Measured on the real gateway through Forge, six models of six that answered replaced one function and five of the six patches deleted the two comment lines above it, which nobody had asked for: the models answered with the function alone, and the rule took the comment with the old text. The limit of the new rule: a comment that the change makes wrong stays unless the reply rewrites it, and a reply cannot delete a comment and keep the item except by `remove` and adding it again.)*
* **Removal** (`remove fn NAME`, `remove struct NAME`, `remove enum NAME`, or `remove type NAME`) is `splice.remove_items`: the item goes, its leading comment and the blank space after it with it. Removals are done first, then the items, so *a rename is a removal plus an addition*. Nothing looks for uses of the removed item: a use that is left is a compile error in the gate, in the compiler's words, and goes back to the model (`tests-failed`). A removal of an item the file does not have is a `[SPLICE_ERROR]<TAB>-<TAB>LINE:patch: remove fn NAME: the file has no such item` line, like the other splice errors; a removal in a file that is being created is `remove-in-new-file`; a `remove` line of another shape is `remove-syntax`.
* **An edition** (`set edition N`, alone on its line like a removal, N a positive integer): in the section of an existing file, the file's `edition M;` line becomes `edition N;`. It is applied with the removals, before the items, so the items are put into a file that already declares N. There is no ceiling and no floor: whether the file builds under N is the compiler's to say, and a too-new or too-old edition is a failure of the gate like any other. Refusals: a second `set edition` in one section is `set-edition-twice`; an N that is not a positive integer (`set edition nine`, `set edition 9;`) is `set-edition-syntax`; a `set edition` in the section of a file that is being created is `set-edition-in-new-file` (a new file starts with its own `edition N;`: one place says it); a file with no `edition` line is `set-edition-no-line`.
  **An `edition N;` line in a section is not that.** Models copy the header of the file by habit, and sometimes a lower one, so such a line is dropped as before (`splice`'s `dropped edition`; the fixtures `s-edition-dropped`, `s-edition-only`, `e-edition-twice-fine` are unchanged). When its N is not the edition the file ends with, the run says so with a line `[CHANGE_NOTE]<TAB>edition-ignored<TAB>path<TAB>...`, which says that `set edition N` is how to change it; a note refuses nothing, and it goes before the refusal lines in the next attempt's feedback when the attempt is refused for something else (the build that needed the edition). *(Added 2026-11-29. Measured on cancho-gateway through Forge: a change needed `src/gateway.cho` to go from `edition 6;` to `edition 9;` to call `tcp_listen_on`; `claude-haiku-5-5` wrote `edition 9;` first in its section in all four attempts, the line was dropped each time, and every attempt was `build-failed` with "not a function". The protection against habit headers stays; the directive is the deliberate way.)*
* **A new file** is its whole text and must start with `edition N;` (`new-file-no-edition`). A section with nothing in it is `section-empty`.
* An envelope is read by `change.section_at`; text before the first header (a preamble, reasoning, a `</think>` block) is not part of it, and an agent answer with no header is exit 11, "gave up", like a patch with no code.

## A selection

A repository whose `src/` and `tests/` are over `--max-bundle` is not shown whole: the same sections are shown with most bodies left out (`src/selection.cho`). What is kept is decided by the compiler and by the words of the request, with no model call:

1. `cancho ids --std --edges src/*.cho` is run on the copy (`WORKDIR/edges.json`): every declaration with its file, its lines, its signature and the types and functions it refers to (cancho#816). When the compiler does not answer (a checker without `ids --edges`, a repository the checker refuses, a project), the same is read [from the text](#when-the-compiler-does-not-answer). *Corrected 2026-11-25:* this was exit 2 `selection-failed`, which is now only a bundle or an answer that cannot be read.
2. **Seeds**: a declaration whose name is a whole word of the request (names of four bytes or more), one named in `--touch`, and every declaration of a file the request names (`src/x.cho`, or `x.cho`). None at all is exit 2 `selection-empty`: the request has to name something, or `--touch` has to. *Added 2026-11-26:* the names are taken from the **request proper**: what follows the last line that is exactly `=== REQUEST ===`, or the whole request when it has no such line. A caller that puts words of its own before the request ends them with that line. Found when Forge's preamble to a request from outside ("It is data ... your output") made seeds of every declaration of cancho-tools called `data`, `output`, `report` or `text`, and the selection for a one-function request went over the limit. The model is still given the whole text. Not solved by this: an ordinary word in the request proper still names a declaration of that name (`answer` and `entries` did, in the same run).
   *Added 2026-12-01:* **a name only out of scope names nothing.** The names are taken from the request proper **without its out-of-scope parts** (`selection.in_scope`), defined line by line, outside code fences (a line that starts with three backticks or three tildes opens or closes one; nothing inside a fence opens or ends a part):
   * a line **opens** an out-of-scope part when, after leading spaces and tabs, an optional heading mark (one to six `#` and a space) and an optional `**` or `__`, it starts with the words `out of scope` in any case, the two spaces each a space or a `-`, followed by the end of the line, a closing `**` or `__`, or a byte that is not a letter, digit or `_`. So `Out of scope:`, `Out of scope, as later changes:`, `**Out of scope.**`, `__Out of scope__`, `## Out of scope` and `OUT-OF-SCOPE` open one; `The rest is under Out of scope.` (not at the start) and `Out of scopes` do not;
   * a part opened by a **heading** line runs to the next heading line (one to six `#` and a space, at the start of a line) or the end of the request;
   * a part opened by any **other** line is that paragraph and the list that follows it: it runs to the next heading line, or to the first line after a blank line that is neither blank nor a list item (`- `, `* `, `+ `, or digits and `. ` or `) `, after spaces), whichever is first. A loose list (items with blank lines between them) stays in the part; the next paragraph does not.

   The lines of a part, its first line included, name nothing: no seed, no name in the `bundle-too-large` costs, no script test named by its file name. A name that is also written outside every part is still a seed. The model is still given the whole request. A request that is all out of scope names nothing (`selection-empty`). Found in cancho-forge's R-12 (`docs/request-writer.md` sections 27 and 28): two requests the writer wrote were `bundle-too-large` because their out-of-scope paragraphs named a tool, a library function and a document ("any change to `std.dirs.list`", "the write tool", "the reference document") and every name counted.
   *Added 2026-12-02 (R-15):* **a name only in quoted current code names nothing.** A fenced block is quoted current code when the line before its opening fence that is not blank, or the first line of the paragraph that line is in, starts (after spaces, an optional heading mark, an optional list marker `- `, `* `, `+ `, `2. ` or `2) `, and an optional `**` or `__`) with the word `Today` or `Before` in any case, not followed by a letter, digit or `_` (`Todays:` is not). Its lines, fences included, name nothing, as an out-of-scope part's; the block after it, a block under `After:`, and the prose are read, so a name also written there is still a seed; a closing fence introduces nothing (the block right after a block is read). *(Measured need and effect: Forge's R-14, tools 69, a request that quotes the code it changes under `Today:` and `Before:` and the new code under `After:`. Measured with this rule on the two forms of that request against the real cancho-tools checkout, `--select-only yes`: the form with backticks is unchanged at 573,589 bytes (its names come from the backticks, and a fenced block has none); the form with none goes from 748,578 to 744,803. The quoted code was not what made it too large: without any of its three code blocks it is still 740,518, and its first paragraph alone 624,056. The rule keeps a quote of current code from adding seeds; it does not make tools 69 fit.)*
   *Added 2026-11-27:* **names between backticks are the names.** The request is read three ways and the first that names something decides: (a) the declarations named between backticks; (b) those and the files named between backticks; (c) every word of the request, as before. So "In `src/x.cho`, `f` is wrong; it fails on the current code" has one seed, `f`: the file says where and is not a seed of everything in it, and `code` names nothing. Measured on the gateway (844,272 bytes whole, limit 400,000): three bug requests that each named one or two functions; before, two were `bundle-too-large` before any model ran (plain words `code`, `value`, `routes`, `body`, `close`, `number`, `upstream` were declarations, and one request named its file); after, all three were selected (4 to 9 seeds, 342,728 to 392,501 bytes) and accepted. A request with no backticks is read as before.
3. **Near**: what a seed refers to and what refers to a seed, one step each way.
4. **Shown**: seeds and near declarations in full; every type in full; of every other function its signature and a `// body not shown: N lines` line; the text between declarations (imports, comments) as it is. A test file is shown in full when it is `tests/X_test.cho` of a `src/X.cho` with a seed or a near declaration, or when it names a seed; of another one, and of a file the compiler did not describe (one in a directory under `src/`), the `import` lines and the first line of each function.
5. **Level 1**, when that is still over the limit: a file of `src/` with no seed and nothing near is its `pub` signatures only. Still over the limit is exit 2 `bundle-too-large`. *Added 2026-11-30:* the refusal says the size of the level-1 selection and the limit (`... over the limit of --max-bundle (438014 bytes; the limit is 400000; each name between backticks, selected alone: `read_lines` 83613, ...): name less in the request`), so whoever narrows the request knows by how much and which name brings in the most: each span between backticks that names something, selected alone at level 1, once, at most twelve (`selection.name_costs`). *Changed 2026-12-02* (cancho-forge docs/request-writer.md section 40): a name's size alone misranks (a file beside a declaration is not read at all, and a name another repeats costs nothing), so the list is now what the selection loses without each name between backticks, the most first, at most twelve of the first 64 different ones (`; the bytes saved without one name between backticks: ...`), and how many save nothing. A request read by its words (case (c) above) has no such list: the refusal says that every word was read, to put the functions to change between backticks, and up to twelve functions the words name, the most written first. The size, the limit and the verdict are as before: replayed on 62 selections of Forge's R-14 to R-16, all the same.

6. **Narrowing** *(2026-12-02, cancho-forge `docs/request-writer.md` section 43)*, when that is still over the limit at level 1 and there is no `--select-from` list (`selection.narrower`). The spans between backticks are read as names, not words: a span is a name when all of it is `NAME` or `MOD.NAME` (a declaration of a module whose last part is `MOD`), either one followed by `(...)`, and after `fn ` or `pub fn `; the name is of 4 bytes or more. A flag (`--root`), a path, a line of code and a name of another module (`buffer.drop`) name nothing here. These and the names of `--touch` are the seeds. While that is over, the name of the request whose leaving out makes the selection smallest is left out (a tie: the first in byte order), never a name of `--touch`. With no name, or none that fits, it is `bundle-too-large` as before. The run says `[CHANGE_NARROWED]<TAB>bytes before<TAB>bytes<TAB>names left out, ", " between them` (`-`: none) after its `[CHANGE_SELECTION]` line. What was left out and is not near another seed is in `bundle.hidden`; a change to it is `item-not-shown`, and the next attempt is shown it and narrowed with it. A request that fits is not narrowed: its selection is as before. Measured: of 28 requests refused for size in cancho-forge's R-14 to R-17, 25 name something and all 25 fit, 18 with nothing left out.

The run says `[CHANGE_SELECTION]<TAB>seeds<TAB>bytes<TAB>level<TAB>by`, `by` being `compiler` or `text`. `WORKDIR/bundle.all` is the whole, `bundle.src` the selection, `bundle.hidden` the functions whose body was not shown (`path<TAB>name`).

**A function that was not shown may not be changed blind.** A change that replaces or removes a function of `bundle.hidden` is refused as `item-not-shown`, before the repository's checks run; the function is added to what is shown and the next attempt gets a new selection with it in full. Adding a function is never refused by this rule.

*Changed 2026-12-02 (cancho-forge `docs/request-writer.md` section 47).* The function is added **by its file and its name, and alone**: that one declaration is shown in full, and nothing is near it. Before, its bare name was added to the names of `--touch`: every declaration of that name in any file became a seed, each with its near step, and for a name like `tool`, `main` or `body` the wider selection did not fit, so the attempt was shown the same code while the refusal said it would be shown more (4 builds of cancho-forge's R-18; with the change all four are shown every function they were refused for, at 268,993 to 381,070 bytes). When even that does not fit, the selection stays as it was, the run says `[CHANGE_SELECTION]<TAB>kept`, and the refusal the model is given ends by saying so: those functions are still not shown, send only the items you change and none whose body says `// body not shown`. The names of `--touch` on the command line are as before: names, seeds, with their near step.

**Measured once, with the stand-in agent** (no model): the 110 files of the cancho compiler as a repository, 4,239,113 bytes whole, and a request that names two functions and a file. The selection is 289,969 bytes at level 1 (15 seeds; 2,415 functions with their body not shown), and the copy, the compiler's answer (1.4 MB of JSON) and the selection take 3.7 seconds together. At level 0 it is over the limit: the signatures of 110 files are more than 400,000 bytes.

What it is not: there is no ranking beyond the backticks above (in a request without them a name that is a common word selects more than it should, and the only answer to "too big" is to name less, or to put the names between backticks), one step is a fixed radius, a use of a static, a field or a variant is not an edge (`ids --edges` does not report them), and a compiler error at a line that was not shown does not widen the selection: only `item-not-shown` does.

### Selection only

*Added 2026-11-30 (cancho-forge `docs/request-writer.md` section 13).* `--select-only yes` runs everything up to the selection (the copy, the bundle, `ids --edges`, the selection itself) and stops: **no agent is run**. Exit 0 with `[CHANGE_SELECTION]<TAB>seeds<TAB>bytes<TAB>level<TAB>by` (or `[CHANGE_SELECTION]<TAB>whole` when the repository is shown whole) and `[CHANGE_VERDICT]<TAB>selected`; exit 2 with the refusal a full run would give (`bundle-too-large` with its size, `selection-empty`, ...). It is the builder's own answer to "would this request fit?", for a step that writes requests and wants to check one before it is filed. It takes `yes` only; `--agent`, `--provider` and `--model` are still required, so the command line is the full run's with one option more. Measured once (the pilot's R-7 requests, 2026-11-30): under two seconds per request; tools 68's request selected 438,014 bytes (refused, as its build was) and gateway 67's 365,887 (selected, as it built).

### What a selection showed: `WORKDIR/bundle.files`

*Added 2026-12-01.* Every run that gets as far as a bundle (a build, and `--select-only yes`) writes `WORKDIR/bundle.files`, what the model is (or would be) shown in full, one line each:

* `PATH`: the whole file (a repository shown whole lists every file of the bundle; a selection lists a file of the sources whose every function is shown, and a test file or a file the compiler did not describe that is shown whole);
* `PATH<TAB>NAME`: one declaration of a file of the sources shown in full (a seed, a near one, or a name of `--touch`), when the rest of that file is not.

A file shown only as signatures or first lines is not in it. When the selection is made again in a run (`item-not-shown`), the file is written again. This is what a caller hands to the retry's `--select-from`, with the files the first patch touched added as `PATH` lines.

### A retry's selection: `--select-from`

*Added 2026-12-01 (cancho-forge `docs/review-retry.md` section 9.2).* A retry is built from the base plus the first build's patch, with a request that adds the review's items, and its own selection can stop fitting where the first one fit (R-5: two retries were `bundle-too-large`). `--select-from FILE` (an absolute path; the file at most 64 KiB, in the form of [`bundle.files`](#what-a-selection-showed-workdirbundlefiles); blank lines skipped) gives what is shown in full instead of taking it from the request:

* **every path must be a file of the bundle** (a `.cho` file of the sources or of `tests/`, or a script test): one that is not, or a line that is not `PATH` or `PATH<TAB>NAME`, is `select-from-missing` (exit 2, nothing run), the path in the message. A `NAME` the file no longer declares (the first patch renamed it) is shown as nothing and refused by nothing. A file that names no path at all, cannot be read, is over 64 KiB or is relative is a usage error;
* **a repository that fits** (at most `--max-bundle` whole) is still shown whole, as without the option: the list is checked and then has nothing to bound;
* **a repository over the limit** is selected as [above](#a-selection), except where the seeds come from: the declarations of a `PATH` line and the `NAME` of a `PATH<TAB>NAME` line, the names of `--touch`, and the functions an `item-not-shown` refusal added (so it still widens the selection). **The request names nothing, and there is no near step**: what is shown in full is what the list says. A list that chooses no declaration of the sources (only test files, say) is `selection-empty`, as a request that names nothing is. A test file is shown whole when it is listed or when the existing rule shows it (`tests/X_test.cho` of a `src/X.cho` with a seed); a listed file the compiler did not describe is shown whole; every type is shown, and the rest are signatures (level 0) or public signatures (level 1) as before;
* **still over the limit at level 1** is `select-from-too-large` (exit 2, nothing run), with the size and the limit, not `bundle-too-large`: the caller's list, not the request, has to say less (Forge's answer is `stands`, `docs/review-retry.md` section 9.2).

`[CHANGE_SELECTION]` says `list` in its last field instead of `compiler` or `text` when the list chose (the declarations are still the compiler's or the text's): `[CHANGE_SELECTION]<TAB>seeds<TAB>bytes<TAB>level<TAB>list`. Given back as it was written, the first build's `bundle.files` gives the first selection again (byte for byte in the gate's case): its near declarations are in it as `PATH<TAB>NAME` and are seeds now, so nothing need be near. The one difference: a test file that names one of those near declarations is shown whole, as a test file that names a seed is. What it is not: a file the caller adds for the patch is shown whole, more than the first build showed of it; the review's items name nothing; and the list is the caller's to make, so a list that leaves out the function a review item is about leaves the model to find it as a signature.

## One attempt

Each attempt starts from a fresh copy of the base (`WORKDIR/tree`), so a retry never builds on a half-applied answer:

1. the agent answers; its exit code decides: 0 go on, 10/11/12 it gave up (`agent-gave-up`, the attempt is lost, the next one is told), anything else (or a timeout) is `provider_error`, exit 4; an answer that is a claim of `=== BLOCKED` is taken or refused here, before anything is applied ([below](#blocked-on-another-repository));
2. **bounds** on the envelope, all reported together: no section (`envelope-empty`), more than `--max-files` (`too-many-files`), more than `--max-bytes` (`change-too-large`), a path that may not be written, the same path twice (`path-duplicate`). A path may be written only if it is relative, made of letters, digits and `_ - . /`, has no empty, `.`, `..` or hidden component (so no `.git`), lies under `src/` or `tests/` and ends in `.cho` (or is a [script test](#script-tests)): `path-absolute`, `path-dotdot`, `path-git`, `path-component`, `path-chars`, `path-length`, `path-outside`. Links cannot lead out: the repository is refused if it has one in `src/` or `tests/`, and a path is written only under those two directories. A path with a file where a directory is needed is `path-conflict`. **Nothing is written when one of these fails**;
3. the sections are applied to the tree (`splice`/`remove_items`; errors as above);
4. **`cancho fmt` runs on every file written** (the compiler's own formatter, nothing hand-rolled). A file `fmt` cannot read is `fmt-failed`, with its words;
5. **the gate**, cheap checks first:
   * **2000-line guard**: a written file that the change takes over 2000 lines is `file-too-long`; so is one that was already over 2000 and grew by more than 50 lines (a file that was already over may take a small change: until cancho-forge's R-19, any added line was refused, and where the change may write no new source file every bug in such a file was unfixable: two of twelve issues there, `tools/archive/archive.cho` at 2,449 lines, thirteen of sixteen attempts refused for adding 1 to 26 lines). The refusal says how many lines the file has and had, and what can be done: a smaller change, or another file the change may write. It no longer says "split it". The bound of 50 is a choice, not a measurement: twice the largest growth seen. A file over the limit can still grow without end, 50 lines a change; that is left to the repository's owner;
   * **a test is required**: see below, `no-test-added`; for a feature the tests must call the new code (`test-not-exercising`); for a feature they must use what each "Done when" item of the request quotes (`done-when-not-tested`, docs/done-when.md); a test the change writes must be one the repository runs (`test-not-run`);
   * **the constraints**, when `--constraints` was given: see below, `constraint-*`;
   * the repo's own `cancho fmt --check src tests` (`fmt-check-failed`);
   * `cancho test --std tests/X_test.cho src/*.cho` for every `tests/*_test.cho` (`tests-failed`, the compiler's or the runner's answer, [cut so that the failures survive](#what-a-failed-run-says)); no such test file at all is `no-tests`. In [a project](#a-project) these two are the project's own `cancho build` (`build-failed`) and `cancho test` instead;
   * for kind `bug`, the tests that were added or changed are run against the **base** and must fail there (`test-passes-on-base`);
6. **`change.patch`** is `diff -ruN base tree` run in the work directory (so the paths read `base/src/x.cho` and `tree/src/x.cho`; `patch -p1` applies it to a fresh copy of the checkout). A tree equal to the base is `empty-change`, unless the run was given [`--allow-unchanged yes`](#leave-it---allow-unchanged).

A refusal is printed as `[CHANGE_ATTEMPT]<TAB>N<TAB>refused<TAB>tag,tag` and its `[CHANGE_ERROR]<TAB>tag<TAB>path<TAB>detail` lines (or the `[SPLICE_ERROR]` lines), and the first 1400 bytes of them are the next attempt's feedback, so the model reads the tag. `[CHANGE_ATTEMPT]<TAB>N<TAB>passed` ends a good run. Everything goes to the console and to `WORKDIR/run.log`.

### Leave it: `--allow-unchanged`

*Added 2026-12-01 (cancho-forge `docs/review-retry.md` section 9.1).* A retry after a review asks the model to change what the review found, and sometimes the right answer is that nothing needs to change. Without this option that answer cannot be given: a reply that leaves the tree as it was passes the gate and is refused `empty-change` ("the change does nothing"), and the next attempt is pushed to change something (R-5: on eight correct first patches, eight retries changed something, one for the worse).

With `--allow-unchanged yes` (it takes `yes` only), an attempt whose tree passes the whole gate and equals the base **ends the run as accepted**: `[CHANGE_ATTEMPT]<TAB>N<TAB>passed`, `[CHANGE_PATCH]<TAB>WORKDIR/change.patch` (written, empty: 0 bytes), and the last line `[CHANGE_VERDICT]<TAB>unchanged`; **exit 0**, as `done`. A caller that passes the option reads the verdict line, not only the exit code, to tell `unchanged` from `done`. The task tells the model how to say it: reply with one section that repeats an item it was shown in full, exactly as it is (an envelope needs a section, and an answer with none is the agent giving up, exit 11). The gate is not lighter: the unchanged tree still goes through every check, so for `bug` and `feature` it is refused `no-test-added` before it can be `unchanged` (the option is for `refactor` and `rename`, which is how Forge builds a retry). Without the option nothing changes: `empty-change`, the retry, and its words.

### A test is required

For kind `bug` or `feature` the change must **add or change at least one test function** (`fn test_...`) in a file under `tests/`: a `test_` item of a written `tests/` file that the base does not have, or has with other text (`splice.changed_tests`). If it adds none the result is `no-test-added` and the retry feedback says so and what to do ("add a test that fails without the change"). `refactor` and `rename` are exempt. This is the answer to the one logic bug of the measurement (M-1, F1 sample 1: a swapped tuple that compiled and passed every existing test). A test that exists is not yet a test that proves something (M-1b: one feature sample's two tests used inputs on which the right answer and the swapped one are equal), so two rules need no model and no mutation engine:

**A bug fix: the tests must fail on the base (`test-passes-on-base`).** After the repo's own checks pass, every `tests/NAME_test.cho` that has an added or changed test function is run against `src/*.cho` of the **base** (`WORKDIR/probe`: a copy of the base with that one test file from the tree put over it, run as the gate runs it). *Every* test function the change added or changed must fail there; the ones that pass are named, and the retry feedback says "a test for a bug must fail without the fix: use inputs on which the buggy code gives the wrong answer". A test that does not compile on the base (it calls something the fix adds) fails there and is accepted: the check is "does not pass on the base", not "fails for the right reason". Test files the gate does not run (not directly `tests/NAME_test.cho`) are not probed. An untouched older test does not have to fail. *(**Corrected:** a test was looked for in the tests' output as `MODULE.NAME ... ok` only. A test file with no `module` line prints `test NAME ... ok`; the real gateway's test files have none, so none of their tests was ever seen as passed and this rule could refuse nothing there. Both forms are read now.)*

**A test the change writes must run (`test-not-run`).** After the repository's tests pass, every test function the change added or changed is looked for in what they printed. One that is not there as passed never ran: its file is not a `tests/NAME_test.cho`, or in a project is in no `[[test]]` of `cancho.toml` (which a change cannot write). It is refused by name, for every kind, and the feedback says to put the test in a file the repository already runs. *(Measured on the real gateway through Forge: asked to change a value that lives under `generated/`, which a change can neither see nor write, `claude-haiku-5-5` added a new file `tests/connect_timeout_test.cho` asserting the new value. No `[[test]]` listed it, `cancho test` passed without it, and the verdict was `done` for a patch that changed nothing and carried a test that would fail. The limit of the rule: it is by name, so a test named like one that another test file runs and passes is taken as run.)*

**A feature: the tests must call the new code (`test-not-exercising`).** A feature cannot be run against the base (the new function does not compile there), so the check is the cheap deterministic part: among the text of the test functions the change adds or changes, some function the change added or replaced in `src/` and made `pub` must be *called* (its name as a whole word followed by `(`, so `mathx.quarter(9)` and `quarter (9)` count, `test_quarter(` and a mention in a comment of the item do not). The text looked at is the tests' own and that of the functions of the same test file they call, and of those they call: a test that reaches the new function through a helper of its file (`key_is(...)`, which calls it) does call it. *(**Corrected:** the helpers were not followed. Measured on the real gateway through Forge with `claude-haiku-5-5`: a correct feature in `ipkey.aggregate`, whose tests use the test file's existing helper `key_is` as every other test of that file does, was refused as `test-not-exercising` on three of four attempts and the run ended `stuck`; the tree it left built, passed the gateway's tests and passed a test of mine it had not seen. Only functions of the test's own file are followed, by name: a helper in another file is not.)* If the change adds or replaces no public function (a private helper, a struct) there is nothing a test could be asked to call and the rule does not apply. `bug`, `refactor` and `rename` are not asked.

**A feature: the tests must show the request's "Done when" (`done-when-not-tested`).** For each item of the request's "Done when" part, every word it quotes between backticks must stand, as a whole word outside comment lines, in the tests the change adds or changes (test functions with their helpers, and script tests): a test of a helper, or of something next to the request, is refused with the item it skips. The rule, its limits and its measurement: docs/done-when.md.

Neither rule checks that the test is *good* (a mutation of the new code is a bigger piece); they close the two holes the real-model run showed: a test that cannot fail on the bug, and a test that never touches the new function.

### When the compiler does not answer

*Added 2026-11-25, after cancho-gateway with an error in it could be given to `--repo` only whole (836 KB), which a small model did not get through.*

`cancho ids --edges` describes one program that passes its check. Three kinds of repository are not that: a [project](#a-project) (several programs, a `main` beside the probes, a package only `cancho.toml` names), a repository with an error in it (the one a `bug` or a broken build is about), and any repository under a checker that has no `ids --edges`. For those, what the compiler said is kept in `WORKDIR/edges.err` and `WORKDIR/edges.json` is written from the text of `src/` instead (`src/textedges.cho`), in the same form, so everything above holds as it is. The line says `text`.

What the text says, and where it is less than the compiler:

* **A declaration** is a line that starts in the first column with `fn`, `struct`, `enum` or `static` (after `pub`, `res`, `val`), up to the line that ends it: the same line when it ends with `;` or `}`, the next line that starts with `}` otherwise. That is the layout `cancho fmt` writes. A file that is not formatted is described badly (a body may be cut short, or run into the next declaration), and nothing checks that it is formatted before the selection.
* **Refers** is a name of the declaration's own file used in it as a whole word, and `a.name` where an `import` line of the file calls a module of the repository `a` and that module declares `name`. Nothing is resolved by type: a local variable named like a function of its file is a reference to it, and so is the name in a string. A comment line refers to nothing.

**Measured once, against the compiler** (a 27-module cut of cancho-gateway that passes its check, 478 declarations): the same declarations, the same lines and the same signatures; the text finds all 585 references between them, and adds 18 the compiler does not have (a local called `key`, `kind` or `code` in a file with a function of that name). For a request that names one function the selection is the same 112,740 bytes either way, byte for byte, and so is the list of functions not shown. A reference the text adds only shows more.

**Measured once, on the repository that prompted it** (cancho-gateway at `d7ba5ff`, 837,629 bytes of `src/` and `tests/`, compiler release 0.1.1, which refuses it; the default `--max-bundle`):

* the selection is 330,944 bytes at level 0, by the text: 9 seeds (the request names `src/gateway.cho` and one function), 922 functions with their body not shown;
* with the stand-in agent and the known one-line fix: `done` in 61 seconds;
* with `claude-haiku-5-5`: `done` in one attempt and 72 seconds, 150,182 input tokens. Shown whole, the same model was `stuck` after four attempts at about 420,000 input tokens each ([A project](#a-project)). It is one run, and its patch also drops the two comment lines above the function it rewrites, which nothing here refuses.

## A bound on the calls

*Added 2026-12-13.* `--attempts` does not bound the money. One attempt is one run of the agent, and the agent asks again, up to three times, when a reply is cut off by its output limit or holds no change. A Forge build with `--attempts 2` made six calls that way, five of them cut off at 16,000 or 32,000 tokens, and cost 0.83 USD (cancho-forge `docs/company.md` section 44.2).

`--max-calls N` is the bound on both together. The calls are the lines this run adds to `WORKDIR/usage.jsonl`, and an attempt that adds none counts as one. When fewer than three are left, the agent is given `--rounds` with what is left. When none is left and no change was accepted, the run stops with `[CHANGE_NOTE]<TAB>calls-spent<TAB>n` and the verdict `stuck`, exit 1.

It bounds calls, not dollars: what a call can cost is the size of the bundle (`--max-bundle`) and the agent's output limit, which doubles after each cut-off up to 32,000 tokens.

## A project

*Added 2026-11-25, after cancho-gateway could not be given to `--repo`: its `src/` holds a `main`, which `cancho test tests/X_test.cho src/*.cho` refuses, and it imports a package that only `cancho.toml` names.*

A repository whose `cancho.toml` (at its root) has a line `[[bin]]` or a line `[[test]]` is a **project**, and its checks are the ones it declares, not a file-by-file run:

* the tree is copied to `WORKDIR/check` and the commands run there, so what a build writes (`build/`, the dependencies it installs) never reaches the tree the patch is made from;
* with a `[[bin]]`: `cancho build`, every binary. A failure is `build-failed` (path `cancho.toml`, the first 1000 bytes of the compiler's answer), and the tests are not run on a tree that does not build;
* with a `[[test]]`: `cancho test`, every set. A failure is `tests-failed` with the path `cancho.toml`. Its output is cut as [below](#what-a-failed-run-says). A project with no `[[test]]` is `no-tests`;
* for kind `bug`, the probe on the base runs `cancho test` in `WORKDIR/probe` and looks for the added or changed test names in what every set says;
* `--test-seconds` is the cap on each of the two commands, not on one test file.
* the task names what each test set compiles (*added 2026-12-02, R-15*): after the frame, a line "Each test set compiles only the files it names in cancho.toml; a test in one of its files can use only these:" and one line `NAME: file file ...` per `[[test]]` of the base's `cancho.toml` (`change.test_sets`: only `name` and `sources`, a list on one line or several; a table with either missing or malformed is left out, so is anything past 64 sets; a repository with no `cancho.toml` or no `[[test]]` gets no block). *(Measured need: Forge's R-14, gateway 71. The model put a unit test in `tests/accesslog_test.cho` that imports `gateway.shared`; the `accesslog` set compiles `src/out.cho src/accesslog.cho tests/accesslog_test.cho` only, and nothing it was shown said so.)*

Everything else is as for any repository: the model is shown and may write the project's sources and `tests/` only (so not `cancho.toml`), `cancho fmt --check` runs on them first, and a `cancho.toml` with neither table changes nothing. *Corrected 2026-11-26: this said `src/` and `tests/` only; see the next section.*

### The sources of a project

*Added 2026-11-26, after cancho-tools (code in `contract/` and `tools/`) and cancho-plot (`lib/`) could not be given to `--repo` at all: neither has a `src/`.*

A project says where its code is: every `[[bin]]` and `[[test]]` of `cancho.toml` has a `sources` line. The **area** of a project is what those lines name outside `tests/`, plus `tests/`; for any other repository it is `src/` and `tests/`, as before. The run works it out once, before anything is made, and writes it to `WORKDIR/area.src`.

* **What a source is**: a directory or a `.cho` file, a plain relative path (letters, digits, `_ - . /`; not absolute, no `..`, no hidden part) that is in the checkout, with no link in it, above it or under it. Anything else, or a project whose `sources` name nothing outside `tests/`, is `repo-invalid` (exit 2), and the agent is not run.
* **Shown**: every `.cho` file of the area. A directory the project does not name is not shown.
* **Written**: a `.cho` file under a source directory, a source file itself, or a file under `tests/`. Everything else is `path-outside`, and the refusal names the sources. `cancho.toml` still cannot be written, so a change cannot add a source.
* **Told apart from tests**: a source is what is not under `tests/`. The checks that said `src/` (the public functions a feature's test must call, the items and lines the constraints count, what the text selection reads) mean the sources.
* **`keep-names`**: its path must be about the area (under `tests/`, in or under a source, or a directory above one); otherwise exit 2, said once the sources are known and before the work directory is made.

**What it does not do.**

* **It reads `sources` lines only when the array is on one line** (`sources = ["a", "b"]`, the form every sibling repository writes). An array over several lines is not read, and a project with no source read this way is `repo-invalid`.
* **A generated directory that `cancho.toml` names is in the area** (cancho-tools names `generated/tally`): it is shown and may be written. Whoever runs the tool bounds that from outside (Forge's `publish_deny`); the tool has no such list.
* **The selection's two conveniences are for `src/` only**: a request that names a file as `x.cho` without its directory, and showing `tests/X_test.cho` because `src/X.cho` has a seed. In a project with other sources the request names functions, or the file by its whole path.
* **Tests are under `tests/`.** A project that keeps its test files elsewhere has them treated as sources: the test checks then find no test in the change.
* **A project with no `[[test]]` is still `no-tests`** (cancho-chain, cancho-opt and cancho-solve are checked by scripts, not by `cancho test`): this change does not reach them.

**Not measured:** no model has been run on a project of this shape, and neither cancho-tools nor cancho-plot has been given to it; the gate's cases are a small project with `lib/` and `tools/` and the stand-in agent.

What follows from running the project's own commands: the checker must be the compiler the project pins (`cancho build` refuses another; that refusal is the `build-failed` text), and a dependency named by a git address is fetched by the compiler into its cache, so **a project with dependencies needs the network** on the first run.

**Measured once, by hand** (macOS aarch64, compiler release 0.1.1, cancho-gateway at `d7ba5ff`, 836,029 bytes of `src/` and `tests/`, one TLS dependency, four binaries, 16 test sets; `--max-bundle 1000000` so it is shown whole):

* with the stand-in agent and the known one-line fix: `done` in 74 seconds, the patch one hunk of `src/gateway.cho`;
* with `claude-haiku-5-5`: `stuck` after four attempts, each `build-failed` with the same compiler error, about 420,000 input tokens an attempt. The same model fixed the same error in one attempt on a 237 KB cut of the repository, so the size of what is shown is what changed.

## Script tests

*Added 2026-11-27. Two audits of real repositories found nine small defects; six could not be given to this command, because what was wrong sat in a program's `main` or needed real files and sockets, and the repository proves such things with scripts (cancho-tools: `tests/conformance/*.py`, run by its CI), which a change could neither write nor have run.*

`--script-tests FILE` names a file of three lines, the caller's and never the repository's:

1. the **directory** of the scripts, under `tests/` (`tests/conformance`);
2. the **command** that runs one script, given to `sh -c` in the root of a built copy, with `$SCRIPT_PATH` (the script's path from the root) and `$SCRIPT_NAME` (its file name) set: `python3 -m unittest discover -s tests/conformance -p $SCRIPT_NAME`;
3. the scripts the model is **always shown**, with one space between (a harness, a short example), or an empty line;
4. optional, `cho`: the scripts are **cancho programs** (added 2026-12-17). Then the scripts are exactly the `.cho` files under the directory,
   each a program with its own `main` that the command builds and runs (for cancho-tools: built with `dev/lib/*.cho contract/*.cho` and run with
   `--build DIR`), and a file there in another language is `path-outside` like any path that may not be written. They are written whole as
   any script is, and formatted with the other `.cho` files written; the bundle lists them as scripts (shown whole only when line 3 or the
   request names them), not as sources; and the task tells the model to write one in cancho, in the shape of the one it is shown.

A file that is not three such lines, or four with `cho` last, is a usage error, before anything runs. With it:

* **A script may be written.** A path under the directory that is not a `.cho` file (with `cho`: that is one) is a script: its section is the whole text of the file (not items), it is not formatted, and it has the form every path has (no `..`, no hidden part). Without `--script-tests` such a path is `path-outside`, as before. An empty section is `script-empty`.
* **A script the change adds or leaves with other text counts as its test** (`no-test-added` otherwise). A feature whose only test is a script is not asked which function its tests call (`test-not-exercising` looks at test functions; a script calls a program).
* **It is run.** After the project's own `cancho build` and `cancho test` pass, each such script is run with the command in the built copy (`WORKDIR/check`), never in the tree the patch is made from. Other than exit 0 is `script-test-failed`, with the **end** of what it said (the last 1200 bytes: an assertion is said last). Only a [project](#a-project) has something built to run: elsewhere it is `script-test-failed` too.
* **For a bug it must fail on the base.** A copy of the base with that one script put over it is built the same way and the command run in it: exit 0 there is `test-passes-on-base`.
* **What the model is shown.** Of the scripts of the directory, the ones of line 3 and the ones the request names by file name are shown whole; of every other one a line with its name and size. The task says that there are script tests, where, and the command.

**The command runs what a model wrote, with the authority of whoever started the run.** A cancho test is held by the compiler's effects; a script is not. So the command is where a sandbox goes (no network, no writing outside the copy, no reading of keys), and that is the caller's to say: this command adds none.

**Measured once** (cancho-tools at `cc18da9`, issue 69: `replace` answers `changed: true` when nothing changes; `claude-haiku-5-5` through the pilot Forge company, the command a `sandbox-exec` wrapper): accepted on the second attempt in 131 seconds. The first attempt's script failed on one of its two cases, the refusal carried that assertion, and the second attempt fixed the code for it. The patch is one new 45-line script and a three-line change in `tools/replace/replace.cho`. Before the command said its own `PATH`, four attempts were lost to a Python without the harness's package: the environment a script runs in is the caller's to say too.

What it is not: the scripts the change did not write are not run (the repository's CI does that), a script is one pass or fail whatever number of cases it holds, and nothing looks into a script to see what it checks.

## Constraints on the shape of a change

`--constraints FILE` is a small closed file of bounds the gate can see, for requests like "keep the test names" or "change nothing but these functions", which the model reads in the task (the file is shown to it) and the command enforces mechanically on the written files. One constraint per line; blank lines and lines starting with `#` are skipped.

| line | meaning | refusal |
|---|---|---|
| `keep-names GLOB` | no `fn` of a file matching GLOB (a path of the sources or of `tests/`, with a `*` only at its end: `tests/*`, `src/diff.cho`) may be removed or renamed. A changed body is fine; a rename is a removal and an addition, so it is caught by the removal. May be given more than once | `constraint-keep-names` |
| `max-added-items N` | at most N items (fns, structs, enums) are *added* to the sources (`src/`, or a project's) (a replaced item is not an addition; items of `tests/` do not count) | `constraint-max-added-items` |
| `max-added-lines N` | at most N lines are added to the sources (the `+` lines of `diff -ruN` of each of them, base against tree; the new tests are not counted) | `constraint-max-added-lines` |
| `only-items a,b,c` | the only items of the sources that may be added, replaced or removed (tests may change freely) | `constraint-only-items` |

Item names are those of `splice.item_delta` (functions, structs, enums, one namespace). A violation is one `[CHANGE_ERROR]` line per constraint broken, with the names and counts in its words, reported together with the other refusals of the gate, and it is the retry feedback like any other. A line that is not one of these four, a number that is not a number, a second `max-added-items`, `max-added-lines` or `only-items`, a glob outside `src/` and `tests/` or with a `*` elsewhere than at its end, a file that cannot be read (or is over 16 KiB) or a relative path is a usage error: exit 2, nothing run, the line number in the message.

### Blocked on another repository

*Added 2026-12-09 (cancho-forge `docs/blocked-on-sibling.md`, section 3, decisions D2.1 to D2.4).* A change can fail because of a fault the change
cannot touch: the compiler, or a library the repository uses. The model may then answer, instead of `=== FILE` sections, with a **claim**:

```
=== BLOCKED cancho
title: the compiler refuses a `match` on a borrowed enum in a loop
The change needs `match` over `&Entry` inside `while`; every attempt that writes it fails with "cannot move out of borrow".
```

The rules (`change.blocked_problem`; the reading and the writing are `src/blocked.cho`); each refusal is a refused attempt, fed back like any other:

| tag | when |
|---|---|
| `blocked-mixed` | the claim is beside a `=== FILE` section, or there are two claims |
| `blocked-malformed` | the name is not 1 to 64 bytes of `a-z 0-9 - _ .`, the line after the header is not `title: ` and 1 to 200 bytes, or the body is empty or over 8,000 bytes |
| `blocked-without-evidence` | no earlier attempt of this run was refused with `build-failed` or `tests-failed`: the tool has seen no failure the claim could be about. A fault seen only by reading therefore ends `stuck`; feedback that asked for "the smallest change that uses what is missing" was measured and reverted, because the model wrote code that avoided it and two of three starts ended a false `done` (cancho-forge `docs/blocked-on-sibling.md` 11.4) |
| `blocked-self` | the claim names the repository being changed: the `[package]` name of `WORKDIR/base/cancho.toml`. Checked before the evidence rule, since no failed build makes it true. A repository with no `cancho.toml`, or none with a `[package]` name, is never refused for it |

A claim that passes **ends the run**: `[CHANGE_ATTEMPT]<TAB>N<TAB>blocked`, `[CHANGE_BLOCKED]<TAB>WORKDIR/blocked.md`, the last line
`[CHANGE_VERDICT]<TAB>blocked`, **exit 5**, and no patch. `WORKDIR/blocked.md` is written by the tool:

```
sibling: <the name>
title: <the title>
attempt: <the attempt that claimed it>

<the body>

## What the tool saw

<the feedback of the last attempt refused with build-failed or tests-failed, as the retry was given it>
```

The last section is the evidence, and it is the tool's: the model writes the body, not this. The tool does not know which names are
repositories; the caller (Forge) checks the name. The task says when the word is allowed, in one sentence after the reply's form.

## The verdict, the exit code, the files

The last line is `[CHANGE_VERDICT]<TAB>done|stuck|provider_error`; with `done`, `[CHANGE_PATCH]<TAB>WORKDIR/change.patch` before it. With a claim that is taken it is `blocked` ([above](#blocked-on-another-repository)), the line `[CHANGE_BLOCKED]<TAB>WORKDIR/blocked.md` before it. With `--allow-unchanged yes` it may also be `unchanged` (exit 0, the `[CHANGE_PATCH]` line before it naming an empty file); with `--select-only yes` it is `selected`.

| exit | |
|---|---|
| 0 | `done`: the patch is written; or `unchanged` (`--allow-unchanged yes`): the tree is the base and the patch is empty; or `selected` (`--select-only yes`) |
| 1 | `stuck`: every attempt refused |
| 2 | usage, or a repository that cannot be used or shown (`repo-invalid`, `repo-copy`, `repo-bundle`, `bundle-too-large`, `selection-failed`, `selection-empty`, `select-from-missing`, `select-from-too-large`); nothing was run |
| 4 | `provider_error`: the agent could not be reached |
| 5 | `blocked`: a claim of `=== BLOCKED` was taken; `WORKDIR/blocked.md` is written and no patch |

`WORKDIR/`: `base/` (the pristine copy), `tree/` (the last attempt's, the changed tree when `done`), `change.patch`, `blocked.md` (when `blocked`), `bundle.src` (what the model is shown; with a selection also `bundle.all`, `bundle.hidden` and `edges.json`), `bundle.files` (what of it is shown in full, [above](#what-a-selection-showed-workdirbundlefiles)), `bundle.txt` and its `.task` and `.feedback`, `agent.log` (the agent's standard error), `usage.jsonl`, `run.log`.

## What it does not do (yet)

* **The selection is not measured with a model.** A repository over the limit is shown as [a selection](#a-selection), which the gate tests with the stand-in agent only: whether a model does as well on signatures as on whole files (share accepted, attempts) has not been run. The agent itself reads at most 1 MiB, so `--max-bundle` stops there. And this repository still cannot be given to `--repo`: its `src/` is several programs, not one that `cancho test tests/X_test.cho src/*.cho` builds.
* **The stale-base rule is Forge's.** The lifecycle doc has Forge apply the accepted patch to the *current* tip at publish and re-derive once (`patch-base-stale`). This command works on the working tree it is given and records no base revision.
* **The gate is the one the task named**: `fmt --check`, the line guard, and either `test` of `tests/*_test.cho` against `src/*.cho` or, in [a project](#a-project), its `cancho build` and `cancho test`. *Corrected 2026-11-25:* this said a repository with a `main` gets that from its own CI, not here; a project's binaries are now built. Other checks (examples, scripts, a doc build) are still the repository's CI's; and `fmt --check` runs on all of `src/` and `tests/`, so a base that is not formatted is refused until it is.
* **A selection from the text is the layout, not the program.** [When the compiler does not answer](#when-the-compiler-does-not-answer), declarations and references are read from formatted text: an unformatted file is described badly, a reference through a local of the same name is one too many, and a use the compiler would resolve by type is not seen. *Corrected 2026-11-25:* this said a project over the limit that does not compile cannot be shown and is `selection-failed`; it is now selected from the text.
* **The required test is not shown to be good.** A bug fix's tests must fail on the base and a feature's must call the new code, but nothing mutates the new code to see that the tests would notice a wrong one.
* **Renames of files, mode changes and binary files cannot be expressed**: the envelope names files to write, never to move or delete, so a whole file cannot be removed (an item can).
* It has none of `build`'s other machinery (effort tiers, memory, the journal, parallel units, resuming a killed run): this is the smallest slice.

## Where this differs from the lifecycle doc

`company-lifecycle.md` section 4.2 describes `repo.change` with a throw-away *git checkout* of `base` in `ev/base/`, an `ev/change.txt` and an `ev/scope.txt` (the allowed paths from `publish_allow` minus `publish_deny`), an output `ev/change.patch` bounded by Forge (`max_patch_files`, `max_patch_lines`, no rename/mode/binary), and a check program that applies it to a second copy and prints `TOTAL a/b`. Here:

* the copy is made with `tar` from a directory, not a git checkout, and carries no revision;
* the allowed set is fixed in the tool (`tests/**.cho`, and `src/**.cho` or [the sources of a project](#the-sources-of-a-project)), not read from `scope.txt`;
* the bounds are on the number of files and the bytes of the model's reply (`--max-files`, `--max-bytes`), enforced on the envelope **before** a patch exists, not on added lines of a patch;
* the gate is run by this command, not by a check program, and prints tags, not `TOTAL a/b`;
* the patch is `diff -ruN base tree`, with those prefixes.

The doc's refusal tags `patch-path-denied`, `patch-too-large` and `patch-kind-invalid` correspond to `path-*`, `too-many-files`/`change-too-large`; `patch-not-applicable` and `patch-base-stale` have no counterpart here.

## Gate

### What a failed run says

A failed test run's output goes back to the model in the next attempt's feedback, at most about 1,000 bytes of it (`change.failures_of`).
When the output is longer, it is not cut from the start (a run whose first kilobyte is tests that passed would hide the one that failed):
the lines that say what failed are kept first, in order, each under the `== test SET` line of its set (a test `FAILED`, a `---- name ----`
heading and the lines under it up to a blank line, a `trapped` line, a compiler `error:` line and the two lines after it, a `Traceback`),
up to two thirds of the room, then the line `[output cut: ...]`, then as much of the end of the output as is left. A build that fails is
still cut from the start (its errors come first), and a script test from the end (a traceback ends there).

A compiler error (a line that holds `PATH.cho:L:C: error:`) is kept from its path, under a header of its own, `== error in PATH`, with the two
lines after it, and not under the set whose line precedes it; the copy the tests ran in (`WORKDIR/check/` in a project, `WORKDIR/tree/` otherwise,
or that directory's name in the path when the work directory is written through a link) is cut from the path, so it is relative to the checkout.
This holds also when the output fits whole. *(Added 2026-12-02, R-15. Measured need: Forge's R-14, gateway 71. `cancho test` prints a
compile error on standard error, which lands in the middle of a line of another set's output: `test test_exp_is_v/.../work/check/tests/accesslog_test.cho:7:1: error: ...`
was kept under `== test jwt`, a set that has nothing to do with it, with the absolute path of a copy the model never sees.)*

**Which assertion failed** (*added 2026-12-02, R-15*). A failed `test.assert` traps, and the runner says `trapped: killed by signal 4` and nothing
about which assertion it was. When the gate refuses `tests-failed` and its output has a `---- NAME ----` heading with a `trapped` line under it,
and the function (NAME without its module) is in a test file the change added or changed a test in, the run probes it (`src/testprobe.cho`): in
`WORKDIR/aprobe`, a copy of the tree the tests ran in (`WORKDIR/check` in a project, `WORKDIR/tree` otherwise), the function is cut after its
k-th assertion (`return 0;` and its blocks closed; `change.assertion_at`, `change.cut_after`) for k = 1, 2, ... and its tests run as the gate ran
them (the project's `cancho test --test SET`, else `cancho test --std FILE src/*.cho`). The first cut whose run has the heading names the
assertion: the refusal is preceded by one line `[CHANGE_NOTE]<TAB>first-failing-assertion<TAB>FILE<TAB>the first assertion that fails in NAME is
line L of FILE: TEXT` (the statement on one line, at most 160 bytes), which goes back to the model with the feedback. An assertion is a statement
`test.assert(...)`, `test.assert_eq(...)` or `test.assert_ne(...)` at the function's top level or inside `region` and `borrow` blocks; one in a
loop or a branch is not cut there. Only the first trapped test is probed, at most 12 cuts, all of them within one more `--test-seconds`. A note
refuses nothing, and no note is given when nothing fits: no assertion, a cut that neither passes nor traps (it does not compile, it times out),
or a function that passes every cut. *(Measured need: Forge's R-14, gateway 68. A dictated test with nine assertions trapped; the feedback said
`trapped: killed by signal 4`, and the model kept a wrong dictated assertion for eight attempts.)*

### A test the request writes out

A request may write out a test word for word. Its writer has not run it, so the task says so: such a test is the writer's proposal, and
when it fails because the test is wrong (it asserts what the request does not mean), the model corrects the test to check what the request
means and keeps the change. The gate is unchanged: the corrected test must still pass, and for a bug fail on the base. (Measured need:
Forge's R-13, gateway 68, a dictated test that looked for `Allow` in a response whose reason phrase is `Method Not Allowed`.)

`scripts/test-repo-patch.sh` (the real compiler, a stand-in agent `tests/repochange/agent.sh` that answers from recipe files, a small repository `tests/repochange/repo/`): the pure functions one at a time (paths, kinds, envelopes, sections, removals, test counting), a feature over `src/` and `tests/` written on one line and made `fmt`-clean, `change.patch` applying to a fresh copy, the original untouched byte for byte (also read-only), a rename (the old function gone), a removal of a missing item and of an item the tests still call (both refused, the retry told), an edition (`set edition 9` on the edition-7 `src/mathx.cho` for a feature that calls the edition-9 builtin `popcount`: the habit header `edition 9;` alone is dropped, the build fails and the retry's feedback starts with the `edition-ignored` note; with the directive the file's first line is `edition 9;` and the patch shows it; `set-edition-twice`, `set-edition-syntax`, `set-edition-in-new-file` and `set-edition-no-line` each through the driver; a header equal to the file's says nothing), `no-test-added` for a feature and a bug and not for a refactor or a rename, a changed test counting, a bug fix whose tests pass on the buggy base (refused, named, the retry told), fail on it (accepted), or are one of each, a feature whose tests do not call the new function, the constraints one by one (a renamed test, too many items or lines, an item that was not allowed) and their usage errors, every bound and path refusal with nothing written outside, the 2000-line guard, `fmt-failed`, an agent that gives up and one that is away, and the usage errors. A project (a `cancho.toml` with a `[[bin]]` and a `[[test]]`, a `main` under `src/`): accepted, built on a copy with nothing of the build in the tree or the patch, `build-failed` for a change the tests pass and the program does not build with, `tests-failed` from a `[[test]]` set, `no-tests` without one, the base probe of a bug, and a `cancho.toml` with neither table checked file by file. A project whose sources are `lib/` and `tools/` with no `src/`: accepted, the area and the bundle, a write outside the area, the base probe, the call check and the line count on `lib/`, a `keep-names` path about nothing of the project, eight project files that are `repo-invalid`, and the text selection of a large one. *Added 2026-12-01:* the out-of-scope parts of a request one function at a time (`tests/programs/change_gate.cho scope`: run7's two shapes, a mention inside a line, a part in the middle, bold, `__`, any case and a hyphen, `Out of scopes`, a loose list, a heading part over blank lines and a fence, a fence that holds the words) and through the driver (a name only out of scope not shown, one also in scope shown, a request all out of scope `selection-empty`, the costs of `bundle-too-large` and a script test named only out of scope); `bundle.files` of a selection and of a repository shown whole; `--select-from` (the first build's `bundle.files` given back gives the same selection byte for byte whatever the request names, a file and a test file listed whole, a declaration alone and no near step, `item-not-shown` still widening it, `select-from-missing` with a selection and shown whole, a repository that fits shown whole, `select-from-too-large`, the list checked one line at a time by `change_gate listcheck`, and its usage errors); `empty-change` and its retry without `--allow-unchanged`, and with it `unchanged` (exit 0, an empty patch, the task's sentence), a real change still `done`, a feature still `no-test-added`, and its usage error. *Added 2026-12-01 (R-14):* a failed run's output cut so that the failures survive (`change_gate failures`: a failure after passing sets, under its set, with its heading and trap, a set with no failure not named, a compiler error with its two lines, output with no failure kept from the end, short output whole) and through the driver (a project whose failing set comes after a kilobyte of passing tests: the feedback names the failing test under its set), and the task's sentence on a test the request writes out. *Added 2026-12-02 (R-15):* which assertion failed (`change_gate trapped`: the first trapped test of several, its module cut off, its set also as a refusal's first line, none without a `trapped` line, no set in a plain run; `assertions` and `cut`: at the top level, in a region and a borrow, after a comment and over two lines, not in a string, a loop or a branch, a struct literal not a block, a cut after the second closing its blocks, past the last none, no such function) and through the driver (three asserts, the second wrong: the retry's feedback starts with the note naming its line and text, and the refusal's tags are unchanged; in a project inside a region, run as the project's set; asserts in a loop: no note); quoted current code (`change_gate scope`: a `Today:` block, fences and all; a `Before` block with a list marker, bold, lower case and a blank line before its fence, the `After:` block read; a `Today` paragraph over two lines; the block right after a block read; `Todays:` and a heading `## Before` with tildes; the line before the fence starting with `Today` when the paragraph does not; a name in a `Today` block and in the prose; a `Before:` line inside a `Today` block opening nothing) and through the driver (a request with no backticks whose `Today:` block alone names `half`: one seed, `half` not shown, the request still given whole; the same block under `Then:` shown); a compiler error in the middle of another set's line kept from its path, relative, under `== error in PATH` with its two lines and not under that set (also in output that fits, with a relative path, and with the work directory written through a link; an `error:` line with no path is a line), and through the driver (a project test that imports what its set does not compile: the retry's feedback has `== error in tests/other_test.cho` and not the copy's path); the files each test set compiles (`change_gate testsets`: gateway 71's shape with a `[[bin]]` and a dependency not read, a list over several lines with a comment and a trailing comma, a set with no name, no list, an unclosed list, a bad string or a bare word left out, none, a torn file) and in the task of a project (and not in one of a repository with no `cancho.toml`). *Added 2026-12-09 (cancho-forge `docs/blocked-on-sibling.md`):* a claim after `tests-failed` and after `build-failed` taken (exit 5, `blocked.md` byte for byte, no patch, no further call), its evidence the tool's when the body forges a refusal, `blocked-without-evidence` in the first attempt and after `no-test-added`, `blocked-mixed` beside a section and for two claims, `blocked-malformed` for each part and the bounds taken at 64 and 200 bytes, and a run with no claim as before; mutants: the evidence rule off, the alone rule off, the evidence section taken from the model. *Added 2026-12-02 (section 47 of cancho-forge's `docs/request-writer.md`):* a retry after `item-not-shown` shown that function alone (two functions of one name in two files: the one refused is shown, the other and its neighbours are not; with a `--select-from` list; a function too big to add: the selection kept, said, and the model told). No case has a dependency (the gate has no network). `sh scripts/test-repo-patch.sh --mutants` breaks one rule at a time in a copy of `src/` (the test probe on the base, the probe on the fix instead of the base, the call check, each of the four constraints, the usage check of the constraints, the `set edition` directive ignored, each of its four refusals off, the directive line left in the section, the `edition-ignored` note off or not fed back, the out-of-scope rule off or each of its ends, fences and closing marks broken, the list ignored or not checked, `bundle.files` not written, `unchanged` refused, given without the option, said as `done` or not offered, the failures cut from the head, not kept, without their set, a heading without its lines, no end kept, the assertion probe off, cutting before the k-th assertion instead of after it, stopping at the first cut that passes, not seeing a trap, not cutting in a region, or wanting a set in a plain run, a `Today` block read, run on past its fence, `Before` not a word that quotes, only the paragraph's first line read, a list marker not skipped, a closing fence not ending the paragraph, a compiler error under its set, with the work directory, or its two lines under the set, the test sets not told, read from any table, or a comment in a list taken for a malformed list, the sentence on a written-out test missing, and others) and requires the gate to go red for each. CI runs them in four parallel shares (`REPOPATCH_SHARD=k/4`, every fourth mutant from the k-th), which together run every one: in one job they took longer than a job may run. `scripts/test-agent-native-ollama.sh` holds `--output change` against a stub model.
