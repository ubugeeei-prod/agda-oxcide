# Mutation testing owned by the repository

Status: adopted by a maintainer without a pull request; the owner may revisit it.

## Decision

`./x mutate DIRECTORY [TEST_DIRECTORY...]` runs mutation testing on the
implementations in a directory. `./x mutate FILE.ml [TEST...]` mutates one
implementation and runs each named test directory or `_test.ml` file, by
default the tests beside it, so one module of a large directory can be
measured against its own tests. The command driver lives in `.x/mutate/`
and the source transformation library lives in `lib/mutate/`.
Record 0107 found that `mutaml` builds against OxCaml
only after patches to it and to `ppx_deriving_yojson`. Those patches would
break again whenever OxCaml's syntax tree changes.

- `Mutate` finds mutation sites with the compiler's own parser
  (`compiler-libs.common`, which ships with the compiler). That parser always
  matches the compiler in use, so OxCaml syntax needs no patch. The program is
  spliced from the original bytes, not printed from the tree, so modes,
  attributes, and unboxed syntax are kept exactly as written.
- Every mutant of a file is compiled into one program, as `mutaml` does. Each
  site is wrapped so that it behaves as written unless the environment variable
  `AGX_MUTANT` names it. Wrappers evaluate each operand once, and nested sites
  do not duplicate text: a chain of 40 additions instruments linearly.
- `mutate_run` copies the tracked and unignored files into `_build_mut/oxide`. It
  removes `-zero-alloc-check all` from the copied dune files and builds the
  tests there in the release profile. If a site does not compile, the compiler
  error's position names it; the site is left out and the build retried. The
  working tree and `_build` are never touched. Then the tests run without a
  mutant, and must pass, and once with each mutant switched on.
- Mutations: negate a condition or a boolean literal, remove `not`, add one to
  an integer literal, drop the right operand of `&&` and `||`, swap a
  comparison or `+`/`-` for its neighbour, and skip a call whose result is
  discarded. Integer arguments of a `create` or `make` function are capacities
  and are not mutated. `[@no_mutation]` excludes an expression or a binding.
- The dependency check accepts `compiler-libs.common` only for development
  stanzas. The mutation library is development-only, and production cannot
  depend on it. The verifier checks authored library dependencies and Dune's
  resolved dependencies, which also cover executables. Test stanzas can use
  development libraries from any directory.

The task is on demand. It is not part of `./x check` or CI, because the score
is information for a reviewer, not a gate.

## Evidence

All numbers were measured on Apple Silicon.

`lib/size_change`: 133 sites. All compiled, none were left out.

| Tests | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: |
| As in record 0107 | 96 | 6 | 31 |
| With the two boundary cases added here | 101 | 7 | 25 |

The run took 67 s, including the incremental build of the copy. The new cases
remove six survivors, five now killed and one timed out. They were real gaps
that the `mutaml` run in 0107 did not report: the upper bounds of `get` and a
negative column count in `matrix`.
The remaining survivors are the equivalent mutants described in 0107, plus
comparisons where an equal value gives the same result.

`agda-oxide/semantics/core`: 605 sites over five modules. All compiled. The
run took 6 min 14 s: 346 killed, 10 timed out, 249 survived. Much of `core` is
exercised by the elaborator's tests, not its own, so passing those test
directories as well gives a fairer score. That is the next measurement.

Every other directory of `lib/` was then run and its survivors triaged. Tests
were added only for real gaps; the remaining survivors were read one by one
and are equivalent: capacities and hash constants, default-limit spellings,
fast paths and checkpoints that change speed but not results, and checks made
redundant by a later check, such as a byte budget tested again before a
closing quote that always follows.

| Directory | Survived before | Survived after |
| --- | ---: | ---: |
| `lib/sexp` | 6 | 1 |
| `lib/alloc` | 12 | 10 |
| `lib/text` | 11 | 2 |
| `lib/text/scan` | 7 | 6 |
| `lib/text/utf8` | 9 | 7 |
| `lib/text/intern` | 14 | 11 |
| `lib/text/build` (after: with the `lib/text` tests too) | 24 | 2 |
| `lib/text/index` | 46 | 19 |
| `lib/text/source` | 2 | 2 |
| `lib/tree` | 28 | 9 |
| `lib/incremental` | 20 | 19 |
| `lib/mixfix` | 36 | 19 |
| `lib/json_rpc` | 44 | 3 |
| `lib/json` | 76 | 11 |

The gaps were mostly unchecked boundaries and failure messages: tests that
accepted any `Invalid_argument` or framing error, so a value rejected for the
wrong reason passed. One whole path was untested: rendering a non-empty JSON
object. `lib/parallel` had only equivalent survivors, worker counts.

## Removal

The task is an experiment and may be removed whenever it stops paying for
itself. Removing it means deleting `lib/mutate/` and `.x/mutate/`, the
`mutate` task and its case in `.x/x.ml` and `.x/x_test.ml`, the `mutate` row
in `.x/README.md`, the mutation-specific dependency cases in `.x/verify`,
and the `/_build_mut/` line in `.gitignore`. Tests added because of its
findings check behavior on their own.

## Open questions

- Should survivors be triaged in the record of each module, or only reported?
- The timeout is ten times the clean run, at least two seconds. Mutants that
  loop count as timed out, not killed.
- Runs are sequential: `fork` is not allowed once other domains run, and the
  tests themselves are short. If a directory's tests are slow, running several
  mirrors in parallel is the way to scale.
