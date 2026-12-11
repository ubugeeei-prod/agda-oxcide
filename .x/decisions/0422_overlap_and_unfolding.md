# Parse overlapping fields and unfolding, and refuse them in the checker

Two declaration forms still stopped parsing in the pinned fixtures:
`overlap ⦃ super ⦄ : IsLawfulFunctor F` in eleven agda2hs record field
blocks, and `unfolding end-η` at the start of seven `opaque` blocks in
agda-categories and cubical.

`overlap` now opens a declaration block like `instance`, and `unfolding`
is a declaration that keeps its qualified names. The checker refuses
overlapping instance fields and still refuses opaque blocks, now also
when `unfolding` stands outside one, so neither form is accepted
before it has a meaning. Treating an overlapping field as an ordinary
instance field would only refuse more programs, but the agda2hs modules
stop at erasure first, so that step can wait for instance search to
honor overlap.

Parser cases keep both forms in their blocks and refuse an empty
`unfolding`; pattern cases check both refusals. The parse of every
fixture file now reports a syntax error for 9 files instead of 26.
