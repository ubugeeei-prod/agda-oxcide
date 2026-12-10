# Preserve written erasure before checking quantities

The concrete tree keeps the two source tokens of `@0` and `@erased` on
declaration signatures, named binders, and anonymous arrow domains. An
annotation is independent of visibility and of dot irrelevance. The parser
records the first annotation while constructing the tree so the checker can
refuse an unsupported language mode without walking the tree again.

Erasure needs a compile-time checking mode, runtime use checks, and quantity
rules for applications and matches. Those rules are still pending. Reject
explicit annotations before elaboration in both the root file and imports.
Reject an explicit `--erasure` option even when there is no written
annotation, since that mode also changes quantities in some constructor
and record signatures. Other quantity annotations remain syntax errors.

Upstream Agda 2.8.0 accepts the checked examples of written erasure and the
pinned agda2hs `Haskell.Prim` at `abc5e129`. agx now parses past its
`@0 ℓ : Level` declaration at `26:3` and stops at the Unicode instance
binder at `111:28`. The executable cases check source intervals and the
elaboration boundary. The safe Agda model proves that the first marker is
retained and that an empty marker excludes written annotations.

[Agda erasure reference](https://agda.readthedocs.io/en/v2.8.0/language/runtime-irrelevance.html)
