# 0093: Sharing checked imports across the files of a request (proposal)

Status: proposed, not implemented. Recorded for the project owner to decide.

## Problem

`agx check A B C` gives every file its own session, so every file checks its
transitive imports again from source. Within one file a module is checked once
(`session.modules`); across files nothing is shared. The cost is the depth of
the import graph times the number of files, and it is most of the time spent
on the standard library fixture.

Measured on the 23 standard-library modules that check, each listed 40 times
in one request with `--jobs 1` (release build, Apple Silicon, `hyperfine -N`):

| Request | Time |
| --- | ---: |
| The 920 files, each in its own session (today) | 1.196 s |
| 40 files that each import all 23 modules | 0.179 s |

The second request checks every module once per file, which is what sharing
would achieve, so sharing would make this request about 6.7 times faster.
The language server would gain in the same way across documents.

## Why it is not a local change

A checked module's scope names global identifiers of its session's core store,
so a scope can only be reused in the session that checked it. Reuse therefore
means either keeping one session across files or copying checked state between
stores. Either one changes guarantees stated today:

- Budgets. With several domains each file has the whole step and source
  budget; with `--jobs 1` the files share one. A file that finds its imports
  already checked would spend less, so whether it fits its budget could depend
  on which files ran before it on the same domain. The README promises the
  same output for every number of domains.
- Store limits. Globals and metavariables accumulate in a shared store, so
  `max_globals` could be reached by a file that alone fits.
- Failures. A failing import leaves `Checking` in `session.modules`, so a later
  import of it would report a cycle. An incomplete check must never be reused
  as a success (AGENTS.md).
- Counts. `checked FILE (N definitions)` counts in the session, so a shared
  session would add up across files.

## Options

1. One session per domain, reused for the files that domain checks in turn.
   Each module records the steps, globals, and metavariables its own check
   used, excluding its imports. A file is charged, once per module in its
   import closure, the recorded cost of every module it finds already checked,
   so every file spends exactly what it would spend alone and the output does
   not depend on scheduling. Any failure, including resource exhaustion,
   discards the session; the next file starts a new one. Root definitions are
   counted per file.
2. Copyable checked state: a module's checked globals and scope, extracted
   with its identifiers renumbered, and installed into a fresh session. This
   is the in-memory form of an interface file and also serves the language
   server and the builtin modules, but it needs a renumbering of terms and
   values through every global table.
3. Interface files on disk, as upstream writes them. This shares work across
   processes as well, and needs a versioned format and invalidation by content
   hash.

Option 1 is the smallest change that keeps today's guarantees. Option 2 is the
step towards 3 and would also remove the per-file check of the builtin modules
recorded in decision 0089.

## Open questions

- Whether recorded costs are independent of the order in which modules were
  checked. Checking imports in the same order in both cases suggests yes, but
  it has not been measured.
- How long a domain may keep a session: memory retained grows with the
  modules checked, and the language server needs a bound and eviction.
- Whether the same module name reached through different include directories
  must be distinguished by path.
