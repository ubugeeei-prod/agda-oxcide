# Compatibility corpus

`git/` contains pinned, locally editable upstream repositories. Gitlinks preserve
the exact revisions; their licenses and per-file notices remain in those
repositories. They are test inputs, not production dependencies. Initialize with
`git submodule update --init`. The top-level fixtures supply the corpus and
its include roots. Agda's nested submodules are outside that scope.

`owned/` contains original agx test cases. A valid case and an invalid case are
different outcomes: a negative test passes only if its expected diagnostic is
produced. An infrastructure error is never an expected rejection.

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

See the [module acceptance snapshot](../bench/history/2026_12_10_dependent_and_record_coverage/README.md)
for native results and scope. The oracle smoke command is `./x oracle`.
