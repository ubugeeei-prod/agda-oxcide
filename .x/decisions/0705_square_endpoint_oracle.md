# Keep checking the first corner of a flipped square

The two-library rerun through 8a14ffff uses the development profile
and eight workers per library. The raw outcomes are linked from the
[roadmap](../../agda-oxcide/roadmap.md#where-the-standard-library-fixture-stands).
These are source checks. A rejection count alone does not establish
which implementation is right.

Pinned Agda 2.8.0 accepts Cubical.Foundations.Equiv.Properties with
the library flags. The call at line 195 supplies the first corner
of flipSquareEquiv as f x. Its first edge is cong f (η x), which
starts at f (s .fst (f x)). The written corner and the inferred
edge need not agree.

To isolate the oracle, check a renamed copy under the library flags
with --double-check in the module's OPTIONS pragma only. A global
--double-check instead fails in Prelude before reaching this example.
The local check rejects the inferred family for Σ-cong-equiv-snd
with UnequalTerms, reporting that a .fst (f x) differs from x.
A second local copy changing only the corner to f (s .fst (f x))
passes that check. agx still encounters a separate dependent pair
constraint in the modified example.

Keep the fixture intact and preserve endpoint checking. Whether to
change the pinned revision or report this upstream remains open.
