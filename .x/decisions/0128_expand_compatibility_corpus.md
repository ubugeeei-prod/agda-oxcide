# Expand the pinned compatibility corpus

Use agda-categories v0.3.0, agda2hs v1.4, and Agda v2.8.0 alongside the
existing standard library and Cubical fixtures. The selected agda-categories
smoke cases pass with the existing standard library v2.4 include root. Its
release documentation names v2.3. The agda2hs release supports Agda 2.8 and
its containers smoke case needs `--no-import-sorts`.

The agda2hs checkout preserves the upstream MIT license file and its Cabal
declaration of BSD-3-Clause. Hash both. Keep source and notices at their
original revisions and audit tracked Agda sources without traversing nested
submodule checkouts. The test scopes use no nested submodules.

Measure agda2hs's base and containers libraries and Agda's shipped primitive
modules with native `agx check`. Run two positive Agda regression cases
against the installed primitives in the upstream oracle. Loading both copies
of the primitive library in upstream Agda creates ambiguous module names.
Keep [native acceptance evidence](../bench/history/2026_12_10_expanded_corpus/README.md)
and oracle smoke results distinct.
