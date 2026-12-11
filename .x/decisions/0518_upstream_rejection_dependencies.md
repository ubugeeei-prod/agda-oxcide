# Declare supporting modules for upstream rejection cases

The upstream rejection inventory now accepts a fourth tab-separated column
for direct and transitive supporting modules. Paths are relative to the
pinned Agda checkout's `test/` directory. Each generated Dune rule receives
only its selected source and listed dependencies, using `test/Fail` and
`test/` as include roots. The Agda oracle copies the same files into a
separate directory for each case. Interfaces and supporting files from one
case cannot affect another.

Both checkers must report the expected first error in the selected source.
An Agda error in a supporting module fails the case even when its code
matches. The native runner continues to check the diagnostic stage and
reason as well as the exit status.

The 23 added cases use unchanged sources from Agda 2.8.0, with imports from
`Common/` and local modules under `Fail/`. They cover imported scope
collisions, relevance, copatterns, coverage, guardedness, builtin constructor
shapes, universe bounds, and indexed unification. Pinned Agda and the native
Dune suite pass all 58 cases. Removing `Common/Level.agda` from an isolated
case that imports it through `Common/Equality.agda` fails both checks. A
second negative probe puts the expected error code in a supporting file and
confirms that the oracle rejects it.

The inventory still takes its options from the source pragmas. Cases that
require additional command-line flags need a way to declare those flags
before they can join this suite.
