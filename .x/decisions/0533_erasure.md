# Check quantity 0 (erasure) as Agda 2.8.0 does

agx refused every `@0`/`@erased` annotation and the `--erasure` option
([decision 0147](0147_preserve_erasure_annotations.md)). The agda2hs
libraries set `--erasure` in their `.agda-lib` files
([decision 0526](0526_library_files.md)), and the feature chapters
`ch35_runtime_irrelevance` and `ch36_modalities` exercise erasure.

## Rule

agx implements the run-time and compile-time modes of the user manual
(`language/runtime-irrelevance.lagda.rst`) and Agda's messages:

- A core binder records quantity 0 (`erased`). Conversion compares it as it
  compares irrelevance, so `(@0 x : A) → B` and `(x : A) → B` differ.
- The elaboration state counts how deep it is in compile-time mode. A
  variable bound with quantity 0 is usable only there
  (`[VariableIsErased]`), and so is a definition, constructor, or projection
  declared with `@0` (`[DefinitionIsErased]`). Postponed lambdas,
  constructor operands, and instance searches save and restore the mode
  with the irrelevance depth.
- Compile-time mode is entered for type signatures, the written types of
  binders, the domains of erased function types, arguments in erased
  positions (explicit, inferred implicit, and instance), and the clauses of
  an erased definition. Without K, constructor and field types stay in
  run-time mode, as the manual says. A definition, data constructor, or where
  function declared in compile-time mode is erased, as Agda's hard
  compile-time mode treats it.
- The domain of a function type that is not erased is run-time code: Agda
  rejects `G A = A → A` for an erased `A`, and so does agx.
- A metavariable created in run-time mode cannot depend on erased
  variables, so unification cannot solve it with one. Agda leaves
  `f n v = len v` with an erased `n` unsolved, and agx rejects it too.
- An erased local instance is a candidate only in compile-time mode. An
  erased instance definition is refused.
- A match on an erased argument at run time follows Agda's `SplitError`
  rules: more than one possible case is `SeveralConstructors`; without K an
  indexed datatype is `NoK`, and a datatype that is not an eta record needs
  `--erased-matches` (`NoErasedMatches`). What such a match binds is erased.
  The rule also applies when the constructor is forced. A literal match on an
  erased argument is refused.
- `--erasure` and `--erased-matches` are honoured options. Erasure
  annotations without `--erasure` are Agda's `[AttributeKindNotEnabled]`.

Refused, sound in the direction of rejection:

- Under `--erasure`, Agda also erases the parameters in constructor and
  field types. agx keeps them run-time, which can only reject more.
- A clause that matches an erased constructor is still checked in run-time
  mode, so `ch35 ex10` is wrongly rejected.
- Erased generalizable variables, erased data, record, and module
  declarations (parse errors today), `@ω`, `@plenty`, and the other modality
  annotations stay refused.

## Evidence

- Probes against pinned Agda 2.8.0 agreed with agx on 26 programs covering
  with-abstraction, where blocks, record patterns and projections,
  copatterns, rewrite, pattern-matching lambdas, implicit insertion,
  postulates, erased modules' members, and the split rules. Each erased
  variable or definition used at run time was rejected by both.
- Unit tests beside the code: `heads_test`, `clauses_test`,
  `expression_test`, `definitions_test`, `records_test`, `datatypes_test`,
  `instances_test`, `options_test`, `pragmas_test`, and `check_test`.
- Feature cases: in ch35, thirteen cases that were refused as unsupported
  or rejected for syntax now agree with Agda (ex01, ex03, ex04, ex07, ex08, ex17 accepted; ex02,
  ex05, ex06, ex09, ex11, ex15, ex16 rejected with Agda's error class); ex10
  is wrongly rejected, as described above. In ch36, ex06 and ex10 are
  accepted and ex11 rejected, as in Agda. ch04 ex12 (an erased lambda
  binder) and ch32 ex08 (`--without-K --with-K`, which enables erasure) are
  now accepted. ch45 ex25 to ex27 now stop at the cubical builtins instead
  of erasure. ch22 ex21 and ex22 stay refused, now naming erased
  generalizable variables. No case is newly wrongly accepted.
- Corpus, all five fixtures on one testbox: 1,229 of 2,919 accepted
  (standard library 892, agda-categories 332, agda 4, cubical 1, agda2hs 0).
  Against the run for [decision 0526](0526_library_files.md), which also
  predates other lanes' work, one module changed from accepted:
  `Categories/Category/BicartesianClosed.agda` timed out at the harness's
  30 s limit under 32 parallel checks; it checks in 16 s alone. No module
  reports an erasure error, and agda2hs still stops at its library's
  `--no-projection-like`.

## Open questions

- Implement Agda's compile-time mode for clauses that match an erased
  constructor, with its exception for constructors that only became erased.
- Erase constructor and field parameters under `--erasure`.
- agda2hs still stops at `--no-projection-like` in its `.agda-lib`, and
  then at reflection (`@(tactic absurd)` in `Haskell/Prelude.agda`).
