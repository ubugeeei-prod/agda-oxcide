# Choose coverage splits as upstream and drop the search below missing cases

Decision [0566](0566_prove_missing_cases_empty_below_the_case.md) proved an
uncovered case empty by splitting the variables that discarded clauses
constrain, at most three levels deep. It extended the single split of
[0166](0166_refine_dependent_coverage.md) and
[0285](0285_refine_coverage_through_field_aliases.md). The coverage
differential of [0599](0599_coverage_differential_and_absurd_clauses.md)
found a definition that this search accepts and pinned Agda 2.8.0
rejects. In seed 4, case `C2339`, the case `x : 2 ≤ 1` is empty only after
two splits, and Agda reports it missing. This record replaces the search
with the rule that Agda actually applies.

## What upstream does

`Agda.TypeChecking.Coverage.cover` in the pinned source
(`.x/fixtures/git/agda`, v2.8.0) works as follows:

- It matches the split clause against the clauses. The first clause that
  is not `No` decides. A `Yes` covers the case. A `Block` lists that
  clause's blocking variables from left to right, merged with the
  constructors that later blocking clauses use at the same variables. A
  variable is marked as overlapping when some later candidate clause has
  no constructor there. If every clause says `No`, the case is missing.
- `continue` tries the blocking variables in order with
  `NoAllowPartialCover`. In `split'`, a variable fails when it does not
  overlap, it is not the last variable, and the split would add a case
  for a constructor that no candidate clause uses whose telescope
  (`isEmptyTel`, after the trailing arguments are inserted) has no empty
  type. The first variable that splits is used, and nothing is undone
  later. When every variable fails, the variables are tried again with
  partial covering allowed.
- `coverageCheck` drops a missing case whose telescope has an empty type
  (`checkEmptyTel`, one split deep), and reports the rest.

So upstream never searches below a missing case. The behaviour that 0566
explained as backtracking is the precomputed check in `split'`. At
`i = +0`, every clause has `+_` at `j`, and `-[1+_]` is not empty, so `j`
fails and `k` is split first.

## What agx does now

- `compile_normal` tries the first row's patterns in order, as before.
  `precomputed_cover` and `blocks_later` port the check. A constructor
  pattern on a variable is passed over when a later blocking position
  exists, every remaining row has a constructor pattern on that variable,
  and some possible constructor that no row uses leaves a case without an
  empty type. `empty_telescope` also looks through the arguments that are
  not yet introduced, as upstream inserts the trailing arguments first.
  When the row's remaining blocking positions belong to arguments that
  are not yet introduced, the next argument is introduced. When nothing
  else is left, every pattern is tried again without the check.
- `cover_missing` reports a case unless one of its arguments, trailing
  ones included, has an empty type. `prove_empty_branch` and
  `empty_proof_depth` are removed.

The left-to-right order of the row's active patterns already matches
upstream's blocking-variable order (`Clauses.normalize`). An absurd pattern
is still split where it stands, because upstream drops a missing case
whose telescope has the absurd variable's empty type.

## Absurd clauses on their own

The differential also found seed 2, case `C99`:

```agda
f : (x0 : ℤ) → {x1 : ℤ} → (x2 : Bool) → Pos x1 → ℕ
f a0 {(pos (suc a6))} _ pos-suc = zero
f a0 {(pos _)} a2 ()
```

The case tree reaches the second clause only at `x1 = pos zero`, where
`Pos x1` is empty. Agda checks the clause on its own, where `Pos (pos _)`
has a constructor, and reports `ShouldBeEmpty`. The continuation of 0599
ran in the context of the branch. `Clauses.check_absurd_clauses` now runs
it once per absurd clause from the root of the definition, after the case
tree is built. It keeps the flags that mark clauses as used by the tree,
and it reports an absurd clause that reaches no case as having an
impossible constructor pattern. In the tree, an absurd pattern only closes
the clause again.

## Evidence

The `clauses` tests, each checked against pinned Agda 2.8.0:

- the `*-cancelʳ-≤-pos` shape is accepted through the choice of `k`, and
  the two rejected variants now report the case that Agda reports, with
  `k = pos (suc n)`;
- `∨-conicalˡ` is accepted through the empty trailing proof;
- a definition whose skipped variable leaves the case `p2` uncovered is
  rejected with Agda's missing case `f .false .true p2`;
- `C2339` is rejected with Agda's missing case.

Coverage differential results, as "agx only accepts / agx only rejects",
with the final generator of 0599. Seeds 1 and 2 were rerun with it. Every
remaining rejection is an unreachable clause, as in 0599. The remaining
acceptance is `C1792` of seed 3. Agda's `-v tc.cover.strategy:20` trace
lists `x0` as the first blocking variable, with `suc` from five clauses,
although they write a dot pattern or a wildcard there. The internal
patterns that Agda's left-hand-side checker produces decide that order.
agx keeps the patterns as written, splits `x1` first, and finds the case
empty through `Fin zero`.

| Seed | Cases | Before | After |
| --- | --- | --- | --- |
| 1 | 2,500 | 0 / 52 | 0 / 51 |
| 2 | 2,500 | 1 / 50 | 0 / 50 |
| 3 | 3,000 | 1 / 52 | 1 / 52 |
| 4 | 3,000 | 1 / 59 | 0 / 58 |

The stdlib sweep accepts 976 of 1,187 modules before and after, with the
same status for every module. Removing the search without the precomputed
check rejected `Data.Bool.Properties.∨-conicalˡ` and 241 modules that
import it, until `empty_telescope` also looked through the arguments that
are not yet introduced. Checking `Data.Integer.Properties`,
`Data.Nat.Properties`, and `Data.Vec.Properties` with interfaces cached
took 2.54/3.05/2.65 s, 0.66/1.56/1.77 s, and 1.29/1.16/1.00 s before the
change, and 2.60/2.49/2.39 s, 1.08/0.91/0.68 s, and 0.92/0.93/0.94 s after
it. These are three runs each, on a shared machine.

Open: agx still checks right-hand sides while it builds the tree, so a
clause that no case reaches is rejected rather than warned about
([0064](0064_elaboration_to_case_trees.md)).
