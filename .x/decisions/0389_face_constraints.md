# Parse cubical face constraints and refuse them in the checker

Cubical Agda writes partial elements with face constraints:

```agda
doubleComp-faces p r i j (i = i0) = p (~ j)
hcomp (λ k → λ { (i = i0) → p2 w j ; (i = i1) → q2 w (j ∨ ~ k) }) …
```

Upstream Agda parses `e = e′` as an expression and accepts it only where a
pattern stands. Parsing every cubical file stopped at the `=` with
`expected right_paren`: 130 of the 1,091 pinned cubical modules, including
`Cubical.Foundations.Prelude` and `Cubical.Core.Primitives`, and two
builtin cubical modules of the Agda fixture.

The grammar now reads `=` directly inside parentheses as `Equal`, a node
that keeps both sides and the source interval. A clause or lambda clause
`=` outside parentheses keeps its meaning, so ordinary definitions,
record fields, and named arguments are unaffected. The checker has no
interval or partial element types yet, so a face constraint in a pattern
or an expression reports `unsupported: cubical face constraints`. It is
never accepted.

Parser cases cover clause and pattern lambda constraints and their source
spans, and the pinned conformance suite checks the lossless round trip of a
face pattern. A lossless dump of all 2,919 pinned fixture files now reports
a syntax error for 101 files instead of 234; ten more files reach the
dump's resource budget, 25 in all. None of the 132 files that stopped at
a face constraint is accepted: 126 now stop at an unsupported option such
as `--erased-cubical` or `--lossy-unification`, and the rest at other
unsupported syntax.
