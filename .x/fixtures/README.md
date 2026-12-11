# Compatibility corpus

`git/` contains pinned, locally editable upstream repositories. Gitlinks preserve
the exact revisions; their licenses and per-file notices remain in those
repositories. They are test inputs, not production dependencies. Initialize with
`git submodule update --init`. The top-level fixtures supply the corpus and
its include roots. Agda's nested submodules are outside that scope.

`owned/` contains original agx test cases. A valid case and an invalid case are
different outcomes: a negative test passes only if its expected diagnostic is
produced. An infrastructure error is never an expected rejection.

`owned/rejected/` groups modules that pinned Agda rejects by category, such as
`positivity`, `termination`, and `unification`. The first line of each module
names the upstream error, as in
`-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].`, and
`./x oracle` confirms that Agda reports it. `rejected_test.ml` requires agx to
exit with status 1 on every module and compares its compact diagnostics with
the category's snapshot in `.snap/rejected_<category>.snap`. Agreement on
rejection is checked; agreement on the reason is reviewed in the snapshot.

The corpus includes the Agda standard library, Cubical, agda-categories,
agda2hs's Agda libraries, and Agda's primitive modules. The manifest records
the exact revisions, upstream Agda 2.8.0 smoke entrypoints, and native
coverage roots. Agda's smoke cases use its positive regression tests and
the oracle's installed primitives. The native snapshot checks the pinned
primitive source files directly. The corpus collector and the verification
driver read `manifest.json` through one [typed parser](../verify/manifest.mli).

The agda2hs v1.4 checkout retains its MIT license file and its Cabal
metadata, which declares BSD-3-Clause. The corpus uses its Agda source as
test input. The versioned results report the Agda source checks, without
exercising Haskell generation or upstream's full regression suites.

Run `./x corpus` to collect agx outcomes for every corpus module. Recorded runs
live in the [benchmark history](../bench/README.md#compatibility-collection), and
the [root README](../../README.md#measured-progress) cites the most recent one.
The oracle smoke command is `./x oracle`.
