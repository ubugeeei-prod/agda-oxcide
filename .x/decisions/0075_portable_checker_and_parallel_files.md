# 0075: A portable checker, and files checked on several domains

## Decision

Every interface from the text primitives to `Check` is declared `@@ portable`.
`lib/parallel` (`agx-parallel`) provides an order-preserving map over domains
for portable functions on immutable data, built on the compiler's bundled
`threads.posix`. `agx check` with several files uses it: up to `--jobs N`
domains, by default all the runtime offers.

Output is produced per file as text and printed by the calling domain in file
order, stopping at the first failing file, so what a request prints does not
depend on the number of domains. With more than one domain each file gets the
whole step and source budget. A request that includes standard input, or
`--jobs 1`, checks in turn with one shared budget as before.

`verify self` checks all specifications in one request.

## Rationale

Owner request (2026-12-10): parallelism. Files named on one command line are
independent, since each is checked in a state of its own, so they are the
smallest change that uses every core.

Portability is a mode that OxCaml checks. Declaring it on the interfaces made
the compiler find every piece of shared mutable state on the path: the
lexer's kind table, the library's shared empty byte string
used for empty token buffers, two filler records with mutable fields for
unused store slots, and the empty scope, empty context, and primitive scopes
as shared values of types not known to be immutable. None had caused a wrong
result, because nothing ran on two domains; each would have been a race the
moment something did. After the change, absence of such state is a property
the build enforces, not one a review has to maintain.

Results cross domains as immutable data (an exit status and two strings).
Diagnostics are formatted in the worker because a channel is shared state.

Per-file budgets under several domains are a deliberate difference. A budget
shared by concurrent workers would need synchronization on the hot path, and
its exhaustion would depend on scheduling. A request stays bounded: at most
1,024 files, each with its own bound.

Processes instead of domains would also use every core and need none of this,
but a process start costs about as much as checking six small files, and an
editor session cannot check in other processes without copying its state.

## Evidence

`.x/bench/history/2026_12_10_parallel_check/`: the 68 specifications in 118 ms
on one domain, 64 ms on two, 37 ms on four, 25 ms on eight; 508 ms as one
process per file. Output is byte for byte identical across job counts.

`lib/parallel`: six named cases (order, every item exactly once, more than one
domain used, one worker stays on the caller, failure after all items ran,
argument validation) and a model proving that results placed by index do not
depend on arrival order. `agx_test`: output equal for 1, 8, and default jobs
on 24 files; the first failing file ends the output at the same place for 1
and 4 jobs; a missing file is an I/O failure for that file; standard input
among files; `--jobs` validated. The dependency check now allows
`threads.posix` beside `unix` and `runtime_events`, all bundled.

## Open questions

- Imports are checked once per file that needs them. A shared, concurrent
  module table would check each module once per request; it needs the module
  graph as the unit of work and a way to publish checked modules across
  domains.
- Scaling stops near eight domains on this workload. Minor collections stop
  every domain; whether that or the uneven file sizes is the limit was not
  measured.
- `prove`, `fmt`, and `lint` still process files in turn.
- The interfaces of `prove`, `workspace`, `lsp`, `fmt`, and `lint` are not
  declared portable yet.
- `Multicore` is fire-and-forget; completion is counted with a semaphore. A
  spawn that fails after others succeeded is tolerated because the calling
  domain also works, but that path is not exercised by a test.
