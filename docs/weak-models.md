# A model that has never seen cancho (design, 2026-11-28)

No model was trained on cancho. What one knows of it is what cancho-code shows it: the primer, the task, and the compiler's answers to
what it wrote. This page is about making that enough for a model weaker than the ones the evaluation was built with. The model it was
measured on is Kolibri 1.1 (Aleph-Alpha, served by cancho-gpu), with Qwen3.8-27B as the check that a stronger model loses nothing.

What was **measured** is marked so; the rest is design. A claim that turns out false is corrected here, in place.

## 1. Where a weak model's attempts go **[measured, 2026-11-28]**

The evaluation of `eval/m8_arm.py` (13 items, 2 runs each, 2,048 tokens an answer, 6 attempts a unit, temperature 0.2, `think: false`),
Kolibri 1.1 and Qwen3.8-27B both on cancho-gpu:

| | Kolibri 1.1 | Qwen3.8-27B |
|---|---|---|
| items done | 0 of 26 | 6 of 26 |
| graded cases passed | 399 of 5,054 | 1,342 of 5,054 |
| answers with no program the agent could read | 116 of 370 | 0 of 195 |
| answers cut off by the bound | 38 | 28 |

Kolibri's answers, read one by one (371 replies in `raw.txt`):

* **About a hundred are the function and nothing else**, with no `edition N;` line: the task says *add this function to project.cho*,
  and the model did. Whole-file mode reads a reply as a program only from its `edition` line, so each was `no-edition`, a lost attempt.
  Qwen always wrote the whole file.
* **13 attempts were refused because `main` was defined twice**: the model added a `main` to a unit's file, which has none (the
  acceptance check brings its own), although the task says so.
* **Most of what was written failed on syntax**, not on meaning: `if` as an expression, `break`, `val`, a stray `&`, a function header
  written another language's way. Qwen's refusals were mostly about meaning (a library variant that does not exist, a linear value left
  live) and its tests.
* **Every model guessed the library**: `utf8.decode`'s shape cost all three models attempts (`Step` has no variant `Ok`), and Kolibri
  paragraphs of guessing.
* With `think: false` Kolibri reasons anyway, in the answer, before the code: that is the 38 cut off.

## 2. The principle

**The agent owns the form, the model supplies the content, and the compiler teaches.** Whatever the agent can put right by itself
without changing what the model meant, it puts right, and says so; whatever it cannot, it answers with a refusal that shows the cancho
way. A strong model is never worse off: an answer that was already right goes through unchanged.

## 3. The steps

In the order of what each is expected to recover, cheapest first. Each is measured on the evaluation above before the next one.

### 3.0 Reasoning where the server keeps it apart **[found while measuring 3.1]**

`ollama.request_body` sent `think: false` always, whatever `--effort` said: the answer was to be the file, not a trace. A model that
reasons anyway then writes its reasoning into the answer, and pays for it out of the answer's bound. With an effort named, the request
now says `think: "<effort>"`, and a server that keeps the reasoning apart (`thinking` beside `response`, as cancho-gpu's and Ollama's
do) answers with the file alone. Without `--effort`, `think` is false, as before.

### 3.1 An answer that is a function is a patch **[step 1]**

* In whole-file mode (`--output file`, the default), an answer with **no `edition` line but code in it** is read as a patch
  (`splice.patch_span`) and spliced into the file as the agent read it (`splice.splice`), as `--output patch` does. An answer that does
  have the line is a program, as today. A patch that cannot be spliced is the same lost attempt as before, with splice's report on the
  standard error.
* In a project unit (the agent was given `<project>.task`), **a `main` the answer adds to a file that has none is taken out**
  (`splice.remove_items`) before the file is written: the driver writes *the file has no main* into every unit's task, so a unit is
  never `main`. A file that has a `main` keeps the answer's.
* Both are said on the standard error, so the call log shows each time the agent changed an answer.

Expected: the `no-edition` attempts become attempts the compiler judges, and the duplicate `main` refusals go. Not expected: more
programs that are right; that is the next step's.

### 3.2 A refusal that shows the fix **[step 2]**

The lessons memory (`docs/memory.md`) already answers a refusal with a `Known pitfalls` block: the fixes other runs found for the same
class of refusal, mined from their journals, never written by a model. The evaluation ran without it. Step 2 runs it, with each
item's memory mined from the **other** items' runs only (`eval/memory_ab.py mine`, leave one item out), from the journals of the three
model runs of section 1.

Mined from those journals **[measured]**: 393 refusals in 80 classes, 29 recallable. The most frequent classes include
`` expected an expression, found `if` `` (10), `` `N` is immutable; declare it with `var` `` (9), and `` `N` is not bound here `` (40,
`break` and `continue` among them).

Found on the way, for later steps:

* **Parse errors carry the rule tag `type-mismatch`**, with that tag's explanation (*an expression's type does not match what the
  context requires*). For `expected an expression, found if` that points a model the wrong way. This is the compiler's, not
  cancho-code's.
* The class of a refusal takes `break` for a name (`` `N` is not bound here ``), so its lesson mixes `break` with every unbound name.
  `break` and `continue` are words of other languages a model brings; the closed list of words kept could hold them.

### 3.3 Later, not built here

A short card before the primer (the pitfalls of 3.2 ranked by how often each model hits them); the exact signatures of the library
functions a task names, from the library's source; tools while the model writes (`check` a fragment, look up a signature); the last
verified unit of the same project as an example.

## 4. Measured

Kolibri 1.1, the 13 items, one run each, temperature 0.2, 6 attempts a unit; the first two rows are section 1's (two runs each).

| | bound, budget | items done | graded cases passed | answers cut off | no program |
|---|---|---|---|---|---|
| section 1, `think: false` | 2,048, 300 s | 0 of 26 | 399 of 5,054 (8%) | 38 of 370 | 116 |
| 3.0, effort `low` | 2,048, 300 s | 3 of 13 | 583 of 2,527 (23%) | 33 of 60 | 1 |
| 3.0 and 3.1 | 2,048, 300 s | 3 of 13 | 390 of 2,527 (15%) | 34 of 59 | 0 (4 spliced) |
| 3.0 and 3.1 | 8,192, 900 s | 2 of 13 | 691 of 2,527 (27%) | 104 of 142 | 0 (2 spliced) |
| 3.0, 3.1 and 3.2 | 8,192, 900 s | 3 of 13 | 703 of 2,527 (28%) | 113 of 155 | 0 (5 spliced) |

**With an effort, the room for the answer decides, not the form.** The server's log of the third row: Kolibri at effort `low`
stops after 4,800 to 5,100 tokens, about 140 s. **[corrected by the last two rows: that is not where it ends its answer but where
the server's 16,384 positions end. The prompt is 11,200 to 12,200 tokens, and with a bound of 8,192 no answer was longer than
5,088 tokens, the prompt and the answer together 16,384.]** The agent starts at the bound it is given (2,048) and doubles it after
each answer cut off, so a unit spends 2,048 and 4,096 tokens (about 180 s) on two answers cut off before the one that would end,
and that one runs past the 300 s the evaluation gives an agent turn. Seven of the 13 items stopped there (two calls, 300 s), with no
answer the compiler saw. Step 1 had little left to act on: four answers were a function and were spliced; with the reasoning kept apart, Kolibri wrote
the whole file. The difference between the second and third rows is within what one run of each can tell apart.

Found on the way, for cancho-code and cancho-gpu:

* **An agent that outlives its turn keeps the server busy.** At the turn's time, the driver stops the shell it started the agent
  with; the agent itself went on (its parent became 1), and its request went on in the server, which answers one request at a
  time, so the next item's first request waited behind it (here
for seconds, since the answer was nearly done; a longer one would take the next turn's time). **[fixed in #132: the agent leads a process group of its own, and the cap ends
  the group.]**
* **cancho-gpu's Kolibri server ended when it answered a client that had gone** (the log's last line is the answer, no error
  after it): writing to a closed connection stopped the process.

The last two rows have a bound of 8,192 from the first answer and 900 s a turn, so that an answer that ends can. They show:

* **The room is the server's, not the bound's.** cancho-gpu's Kolibri holds 16,384 positions (its `ends`), and cancho-code's
  prompt (the primer, the task, the file, the refusal) takes 11,200 to 12,200 of them. What is left, about 5,000 tokens, is less
  than Kolibri at effort `low` reasons for a unit: three answers in four end there, cut off, with no file in them.
* **Steps 1 and 2 had little to act on.** The agent spliced two and five answers; of the attempts the driver judged, 9 and 14 were
  refusals (33 and 34 gave up, cut off). The memory's `Known pitfalls` block was in 5 of the 76 prompts of the last row. The two
  rows are the same within what one run of each can tell apart: step 2 is not measured by this evaluation, since a weak model's
  attempts do not reach the compiler often enough for a lesson to be recalled.
* The 900 s gave the items that verify units more attempts (691 graded cases passed, where 390 had at 300 s), not more items done.

**The stronger model loses nothing [measured, 2026-11-29].** Qwen3.8-27B on cancho-gpu, section 1's settings (`think: false`,
2,048, 300 s, two runs), with the agent of 3.0 and 3.1 and no `--effort` (so `think: false` as before):

| Qwen3.8-27B | items done | graded cases passed | answers cut off | spliced | `main` taken out |
|---|---|---|---|---|---|
| section 1's agent | 6 of 26 | 1,342 of 5,054 | 28 of 195 | | |
| the agent of 3.0 and 3.1 | 7 of 26 | 1,516 of 5,054 | 31 of 194 | 0 | 0 |

Neither change acted on Qwen's answers: every one was a whole file, as in section 1. The difference between the rows is between
runs (Qwen on Ollama, section 1's agent, passed 1,490).

What comes before step 2 can be measured, then, is room: a prompt that leaves a reasoning model space to finish (a shorter primer,
or a server that holds more positions), or a model that does not reason at length.
