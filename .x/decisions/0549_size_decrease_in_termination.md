# Size decrease in termination checking

## Decision

Count a variable `j : Size< u` as below `u` in a call matrix only where
Agda 2.8.0's termination checker counts it, and compare sizes with Agda's
integer orders. This replaces the termination bullet of
[sized types](0535_sized_types.md), which counted every such variable.

- A variable witnesses a decrease through its bound only when it is
  usable, as in upstream's `usableSizeVars` (`Agda.Termination.Monad`):
  bound in a constructor pattern of a datatype, of a record declared
  `inductive` without eta, or of `↑_` in a dot pattern; or bound at the top
  of a clause after a coinductive projection, with no other projection in
  between. A record with eta, or one not declared inductive, counts as
  possibly coinductive (`isEtaOrCoinductiveRecordConstructor`). No clause
  matches a coinductive constructor, so upstream's `stripCoCon` has nothing
  to hide. A column without
  structural descent under `--without-K` (`setMasks`) offers only its bare
  variable.
- The columns of a function defined by copatterns come from its parent's
  parameters before the projection and from the field's own arguments after
  it, so the projection between them decides which of them are usable.
- The bound is compared only with a pattern variable (`compareVarVar`),
  never with a constructor or dot pattern as a whole.
- Orders count how much smaller an argument is, as upstream's `Order` does
  before its cutoff: `↑_` in an argument is an increase by one, in a pattern
  a decrease by one, and the bound adds one more. A later decrease can cancel
  an increase, so `j : Size< ↑ k` is below the pattern `↑ k` and equal to
  the pattern `k`. A cell keeps only its sign, as Agda's default cutoff does.
- Under `--sized-types` a clause is eta-expanded over the rest of its type
  (`etaExpandClause`): the body is applied to new parameters, which a call
  matrix may relate to the callee's.
- The termination walk reads the type of every pattern variable: the
  function's telescope for its parameters, and the constructor's telescope
  at the scrutinee's parameters for the fields of a split. A field that is
  the target index of its constructor is the scrutinee's index
  (`suc {i} j n : Nat k` gives `i = k`), and a variable already in scope
  that an index solves by a term that is no pattern, such as `∞`, becomes
  that term: Agda's dot pattern, below which `compareVar` sees nothing.

## Rationale

agx took a bound from the function's own type for every parameter. That
proved `⊥` from `wf i j = acc (wf j)` with `j : Size< i`, since `∞ : Size< ∞`
([0527](0527_size_constraints.md)): Agda rejects `wf` because `j` is a plain
argument. The other siblings it accepted were the arguments after the
projection of an inductive record without eta, and a bound compared with the
dot pattern `∞` that the case tree had left as the original variable.

Agda's orders are integers; agx's call matrices are three-valued. Keeping
the integers only inside one comparison gives the same signs as Agda's
cells, which is what its default termination depth keeps. The old rule
compared the bound with the whole successor pattern to recover the common
case; the integer order is exact.

Agda tries the call graph without dot patterns and then with them; agx
compares with the shapes of the case tree, which correspond to the second
try. A variable that a dot pattern repeats under a constructor is usable in
both.

Eta expansion is limited to `--sized-types`, where it decides which sizes
are usable. Without sizes it would only add equal columns.

## Evidence

- `.x/fixtures/owned/rejected/sizes/` holds seven modules that pinned Agda
  2.8.0 rejects with `TerminationIssue`, confirmed by `./x oracle`: the `⊥`
  derivation, a `where` helper, the projection of an inductive record, the
  `∞` dot pattern, a record without eta and without `inductive`, a record
  with eta, and a bound `Size< ↑ k` compared with `k`. Before this change
  agx accepted the first four.
- `.x/fixtures/owned/sized_recursion.agda` holds sized recursion that Agda
  accepts. Its parameter and index bounds of constructor fields, its
  inductive record without eta, and its successor bound were rejected
  before; copatterns over `Thunk`, `Conat`, and `Delay` still check.
- Unit cases in `termination_test.ml` exercise each rule; each source was
  also checked with pinned Agda 2.8.0, which agrees on all 16.
- All `ch43_sized_types` feature cases still agree with Agda.
- Standard-library corpus on a 32-vCPU testbox, base `268af21c` against
  this change: 937 of 1,187 modules checked in both, with the same outcome
  for every module. `Size`, `Relation.Unary.Sized`, `Codata.Sized.Thunk`,
  `.M`, `.Conat`, `.Conat.Literals`, `.Delay`, `.Delay.Categorical`,
  `.Delay.Effectful`, `Data.Tree.Rose` and its `Properties` and `Show`,
  `Data.Tree.Binary.Show`, and `Text.Tree.Linear` stay accepted.

## Open questions

- An increase or decrease of more than one inside a constructor pattern is
  still cut to three values between fields, which can reject a program
  Agda accepts.
- Agda inlines with-functions for termination checking; agx's with-function
  parameters are plain arguments, so a size that a constructor pattern of
  the parent bound is not usable there.
