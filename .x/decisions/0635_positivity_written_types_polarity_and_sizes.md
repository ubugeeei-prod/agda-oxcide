# Read constructor types as written, POLARITY pragmas, and sized indices

[0588](0588_positivity_occurrence_graph.md) left three differences from
pinned Agda 2.8.0's positivity checker. This record closes them.

## Constructor types as written

agx stores a constructor type after evaluating it. A function of the
mutual group whose clauses come before the datatype's constructors is
therefore unfolded in the stored type:

```agda
data D : Set
H : Bool → Set
H true = D
H false = D → ⊥
data D where
  c : H true → D
```

agx accepted this. Agda rejects it: "D is not strictly positive, because it
occurs to the left of an arrow in the second clause in the definition of H,
which occurs in the type of the constructor c in the definition of D".
Upstream reads the constructor type it stored, which is the elaborated
type, not a normal form. It normalises the fields without unfolding the
functions of the block, because their termination is not yet confirmed.

Datatype elaboration now passes each constructor's type as elaborated
(`Positivity.complete ~written`), closed over the parameters like the
stored type. The group reads a field from it, except in these cases, where
it reads the stored type:

- a field that is a function type only after unfolding (`c : H true` with
  `H true = D → D`), as upstream's `telView` reduces the codomain to
  expose it;
- the target, for the same reason;
- a field that mentions a global created while its constructor type was
  elaborated, such as a `let` binding, which upstream substitutes;
- a field that mentions nothing created since the group opened, because
  anything older unfolds in both types. This only saves normalising the
  written field again.

The mentions that link functions to the group are read from the same
types. A function that mentions no type of the group now joins it when a
constructor applies it, as upstream's block holds it. In
`data D : Set; F X = X → ⊥; data D where c : F D → D`, the error now names
the walk through `F` as Agda does.

## POLARITY pragmas

Compat lane A accepted the pragma only inside the embedded
`Agda.Builtin.IO` and ignored it there (`81103c8b`). Upstream handles it in
three places:

- The fixity pass (`Agda.Syntax.Concrete.Fixity.fixitiesAndPolarities`)
  collects the pragmas of a block. It looks into mutual, abstract,
  private, instance, macro, and opaque blocks, but not into modules or
  where blocks. A block's pragmas replace those of the enclosing block.
  The pass reports `EmptyPolarityPragma`, `UnknownNamesInPolarityPragmas`
  (the name is not declared by the block), and
  `PolarityPragmasButNotPostulates`. It raises `MultiplePolarityPragmas`.
  The parser reports `UnknownPolarity` and reads the word as `*`.
- The scope checker gives the polarities to the postulate of that name.
  `checkAxiom` stores them as `defArgOccurrences`. It warns
  `TooManyPolarities` when there are more polarities than the type has
  arguments. `abstract` puts `Mixed` before them for the parameters of the
  enclosing module.
- The nicifier rejects a pragma inside a `postulate` block.

agx does the same. `Declaration_warnings` reads the pragmas and reports
the warnings and the error. `declarations_hiding` gives each block that is
not a keyword block its own pragmas. `declare_signature` stores a
postulate's occurrences in `Session.occurrences`, which the positivity
checker already reads for definitions outside the group. A pragma may
follow the datatype that uses the postulate. The four POLARITY warnings
are now decided, so `--warning=error` no longer refuses them.
`Agda.Builtin.IO`'s `IO` is strictly positive in both arguments.

Oracle runs for the pragma: the pragma after its use is accepted. A
pragma for a function, a datatype, or a record warns and has no effect.
A pragma for a name of an inner module warns. A pragma inside a mutual or
private block applies to the block's postulate. A postulate of a
parameterised module keeps its polarities after `open N ℕ`. `_` lets
`F (D → ⊥)` pass. `-` under `-` is `JustPos`, which is not strict.

## Sized indices

Upstream's `computeOccurrences` counts the first index as a parameter when
its type is `Size` or `Size< j` (`sizeIndex`, issue #2554):

- the index occurs in the definition, with the datatype's starting value,
  not as an index;
- the first field of each constructor stands for it, and its type is not
  read;
- the target's size index is skipped.

After the check, `sizePolarity` makes an index of type `Size` covariant
when every constructor passes its check. As a side effect, it stores the
index's occurrence as `JustPos` and forgets the occurrences of the later
indices. agx does both. It reads the second through `Sizes.polarities`,
which implements the same check.

Agda therefore accepts

```agda
data D : Size → Set where
  c : (D ∞ → ⊥) → D ∞
f : D ∞ → ⊥
f (c g) = g (c g)
bad : ⊥
bad = f (c f)
```

under `--sized-types`. `--safe` forbids that option. agx follows upstream
here, and a unit test pins the acceptance.

## Evidence

The table counts generated blocks that agx and pinned Agda 2.8.0 decide
differently. AP is accepted by agx and rejected by Agda; PA is the
reverse. "Early" is the generator's new mode, which can define the group's
functions before its types.

| Seed, cases | Mode | Before AP / PA | After AP / PA |
| --- | --- | ---: | ---: |
| 2, 1,500 | as before | 0 / 0 | 0 / 0 |
| 3, 6,000 | as before | 0 / 0 | 0 / 0 |
| 4, 2,000 | as before | 0 / 0 | 0 / 0 |
| 5, 1,500 | early | 5 / 0 | 0 / 0 |
| 6, 2,000 | early | 9 / 0 | 0 / 0 |
| 7, 1,500 | early | not run | 0 / 0 |

The first 1,000 early cases of seed 6 are pinned in `positivity_test.ml`,
beside the 1,500 of seed 2.

The pinned corpus ran on a dedicated testbox (`--jobs 28`, release builds
of `d1ad58b7` with and without the first three changes). The standard
library accepts 996 of 1,187 modules either way, with identical output for
every module. agda-categories accepted 440 and 437 of 502. The three
modules that differ, `Categories.Category.Cocomplete.Finitely` and
`Categories.Theory.Lawvere.Instance.{Identity,Triv}`, hit the 30-second
deadline in the second run. Run alone, each takes about 12 s with either
build (11.92 / 11.94 s, 12.67 / 12.60 s, 12.56 / 12.62 s). Every other
module has the same outcome, and about 40 modules time out in both runs.

Cachegrind on the same testbox, against `37ccab2c`, finds 0.04% to 0.05%
more instructions on `Data.Nat.Properties`, `Data.List.Properties`, and
`Codata.Sized.Colist.Properties`. Two later changes reduced the cost of
the first version, which was 0.23% to 0.41%. A written field is read only
where it can differ from the stored one, and pragmas are matched in place
([measurements](../bench/history/2026_12_12_positivity_written_types/README.md)).

The 68 mutation survivors that the coverage lane listed for `315c7fc7`
were reviewed by hand. Two of them could change a verdict:

- a projection applied to its parameters alone keeps one of them;
- a literal split's fallback is skipped when mentions are collected.

New tests kill both, which was checked by applying each mutant. The
survivors in the group's candidate test, which a function declared before
the datatype exercises, are covered by the new early generator cases and
fixtures. The others reviewed change only diagnostics or nothing:

- the growth of the node array and its keys, which order the reported
  walk;
- fuel ticks;
- arity overcounts, which add only `Unused` positions;
- the HIR dump's `positive` summary.

The mutation tool was not rerun.

## Open questions

- Upstream gives a postulate the polarity `polFromOcc` of each pragma
  occurrence. Conversion then skips a `Nonvariant` argument, so with
  `{-# POLARITY F _ #-}` it accepts `refl : F ℕ ≡ F ⊥`. Size subtyping
  also uses the covariant arguments. agx's unifier reads polarity only
  from functions' clauses, so it rejects these.
- `--polarity` annotations and `ExplicitPolarityVsPragma` are not
  supported.
- A field that is a function type only after unfolding is read from the
  stored type. Upstream's `telView` keeps that field as the reduct wrote
  it, not normalised with the functions of the block unfolded.
- Agda names a projection `R.f` in a positivity message where agx says
  `f`.
