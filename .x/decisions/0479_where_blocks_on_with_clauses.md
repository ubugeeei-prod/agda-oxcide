# Where blocks on with clauses

agx refused a where block attached to a clause that ends in an ordinary
with ("unsupported: a where block on a with clause"). Pinned Agda 2.8.0
accepts it:

```agda
f : Nat → Nat
f n with g n
  where
  g : Nat → Nat
  g m = suc m
... | zero = zero
... | suc m = m
```

## Scope

Probes against pinned Agda fix the scope:

- The block is in scope in the with-expressions and sees the clause's
  variables.
- The with-clauses below cannot see it. `... | zero = g 0` is NotInScope,
  and so is a name from the block in a nested or renamed sibling clause.
- The block is a module over the clause's variables. A with-expression that
  reduces to one of them is WithOnFreeVariable, as in `it = n` then
  `with it`. So is `with n` itself, or `with k | id n`, once the clause has
  a block. Without a block, the same expressions are accepted.

Because the block does not reach the with-clauses, the auxiliary function
needs no remapping of the block's definitions onto its telescope. The block
is lifted over the parent context like any other where block. Its
definitions are referred to only from the with-expressions, which are
checked in that context and passed to the auxiliary as arguments.

## Change

`Auxiliary.with_` checks the block around the inference of the ordinary
with-expressions, then restores the scope before abstracting. Inside the
block, the with-item check treats every clause variable as bound outside the
definition. The `local_block_tree` hook became the polymorphic
`local_block`, so the same lifting serves clause bodies and
with-expressions. An inline-only with still carries its block to the final
match, as before. A named where module on a with clause stays unsupported:
`Patterns.build_nodes` refuses it first.

## Evidence

- `.x/fixtures/owned/scoped_helpers.agda` is accepted by pinned Agda and
  agx. It covers a block used by one and by two with-expressions, a block
  using a clause variable, and a where block on a with-clause below.
- `rejected/with/helper_scope.agda` (NotInScope) and
  `rejected/with/helper_bound.agda` (WithOnFreeVariable) are rejected by
  both. `./x oracle` confirms the upstream errors.
- `auxiliary_test.ml` pins the same three behaviors.
- Corpus: the only pinned site, `Data.List.Relation.Binary.BagAndSetEquality`
  line 305, is still blocked earlier by an import
  (`Data.List.Relation.Binary.Subset.Setoid.Properties` 83:21). No module's
  outcome changes, because the new path runs only where agx previously
  refused the clause.

## Open questions

- A where block over an inline with that is followed by an ordinary with
  scopes over the ordinary with-expressions in the inline auxiliary. Agda
  was not probed for that mix.
- agx's message for WithOnFreeVariable is the existing "cannot with on a
  variable bound outside this definition".
