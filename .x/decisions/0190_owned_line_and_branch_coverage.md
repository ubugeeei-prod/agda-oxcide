# 0190: Measure line and branch coverage with an owned instrumenter

The verification report and the README figure have said "line and branch
coverage: not measured" since they were added. Record 0107 found that
third-party OCaml tooling needs patches to build against OxCaml, and those
patches break when the syntax tree changes. Record 0108 answered that for
mutation testing by reading sources with the compiler's own parser and
splicing the program from the original bytes. Coverage takes the same route.

## Decision

`lib/cover` finds the points of an implementation, wraps them, and turns the
record of a run into a report. It is a development library, outside the
production dependency graph, and uses `compiler-libs.common` only.

- A **region** is code that runs together: a function body, a computation at
  the top of a module, one arm of a decision, and what follows a step that may
  raise, which is the rest of a sequence and the body of a `let` whose bound
  expression computes. Without that last kind a function whose first statement
  always raises in the tests would have all its lines counted.
- An **outcome** is one way a decision can go: an arm of `if`, including the
  `else` that the source leaves out; a case of `match`, `function`, or `try`;
  the body of a loop; and both ways an `&&` or `||` can go. Counting the
  short-circuit operators is stricter than counting arms: `if a && b` needs a
  test with `a` false as well as one with `b` false.
- A **line** counts when an expression starts on it, and belongs to the region
  of the first such expression. Comments, type definitions, patterns, and
  closing brackets are not lines of code.
- `assert false` and a refuted case are never reached and are not counted.
  `[@no_coverage]` on an expression or a binding leaves it out, as
  `[@no_mutation]` does for mutants.
- A wrapper is `(hit; e)`. The compiler treats a sequence as a value when its
  last expression is one, so a wrapped top-level value keeps its polymorphic
  type. The `else` an `if` leaves out is added as `else (hit)`, and the left
  operand of `&&` becomes `(if l then true else (hit; false))`. A body that is
  itself a function is not wrapped, because a sequence there would split one
  curried function into two.
- The prelude and every wrapper stay on the line they belong to. The
  instrumented program has the lines of the source, so compiler positions and
  backtraces need no translation.
- Each source has its own hit vector, named by a digest of its key. A shared
  name would be shadowed when one instrumented module includes another, and
  the wrong vector would be written out of bounds.
- Hits are bytes that are only ever set. A portable function may not write
  shared mutable state, and here every domain writes the same value, so the
  prelude reaches the vector through `Obj.magic_uncontended`. A probe on the
  pinned compiler accepted the wrappers in portable functions, in functions
  that return stack-allocated and unboxed values, under `-zero-alloc-check
  all`, and under `-alert @unsafe_multidomain`.
- When the program exits, each module that was reached appends one line,
  `KEY HITS`, to the file named by `AGX_COVER`. Appending keeps the records of
  many processes apart; a report joins them with a pointwise or, which the
  specification proves commutative, associative, and idempotent.

## Evidence

Instrumenting all 101 implementations under `lib/`, `agda-oxcide/`, and `.x/`
gives 14,594 points, of which 8,050 are outcomes, over 16,358 lines of code.
Every instrumented file parses again, none gains or loses a line, and no point
had to be left out for not nesting.

The first version put the added `else` at the end of the `if`. Nine files
failed to parse: the location of an `if` written in parentheses includes the
parentheses. The `else` now follows the arm.

## The task

`./x cover [--missed] [--tests DIRECTORY]... [DIRECTORY...]` copies the
working tree into `_build_cover/src`, builds it with the points of every
implementation below the directories wrapped, and runs the tests with
`AGX_COVER` naming one file for all their records. The copy, the located
compiler errors, and the retry that leaves out a point that does not compile
moved from the mutation driver into `lib/mirror`, which both tasks now use.
The report goes to the terminal, to `.tools/coverage/report.txt` with every
missed line and outcome, and to `.tools/coverage/coverage.json`.

Tests that passed before are run again with `--force`: a run records only what
it reaches. A failing test fails the task, so a number is never printed for a
suite that does not pass with the counters in place.

Measured at `a14b938` on Apple Silicon, with the implementations under `lib/`
and `agda-oxcide/` and every test of the workspace:

| Implementations | Lines reached | Outcomes reached |
| ---: | ---: | ---: |
| 90 | 13,363 / 14,351 (93.1%) | 6,233 / 7,275 (85.7%) |

Every test passes with the counters in place, allocation tests included. The
first run takes 77 s, most of it building the mirror; a run after a small
change takes 8 s to 36 s. Two runs in a row gave the same counts.

In the first run three points did not compile and were left out: bodies of
the form `f (stack_ x) [@nontail]`. The location of an expression stops
before its attributes, so the wrapper closed before `[@nontail]` and the
attribute no longer stood on a call. A wrapper now goes around the attributes
as well, and no point is left out.

Nine files are at 100% of both measures, among them `lib/json`, `lib/sexp`,
`lib/text_scan`, and `lib/text_utf8`, where mutation testing had already
found the gaps. The lowest in lines are `agda-oxcide/semantics/library` at
75.0% and `agda-oxcide/semantics/dump/hir_dump.ml` at 76.5%.

## Open questions

- A call that raises in the middle of a multi-line expression still counts the
  lines after it. Wrapping every argument would cost more than it tells.
- Whether the measured numbers should replace "not measured" in the
  verification report, and whether any threshold should gate `./x check`.
- A record is appended by every process that links a module, so the file of a
  run grows with the number of processes. It was 1 MiB for the whole suite.
