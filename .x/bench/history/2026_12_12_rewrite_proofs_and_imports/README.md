# Dependent rewrite proofs and qualified imports

Fresh processes checked `Data.Nat.Properties` and its imports in the pinned
standard library at `2a5a0dec` on an Apple M2 Max, Darwin arm64, using
OxCaml 5.4.0+ox and Dune's development profile. Every invocation exited
successfully with the same 2,099 definitions. Each round ran all three
binaries serially, rotating the starting binary. After three warm-up
rounds, nine rounds measured elapsed time including process startup and
output collection. [Raw milliseconds](nat_properties_ms.csv)

| Binary | Median ms | Range ms |
| --- | ---: | ---: |
| Baseline at `4ea3a26e` | 391.37 | 385.09–410.82 |
| Updated rewrite proofs at `fde1189e` | 387.01 | 384.71–392.56 |
| With qualified imports (decision 0671) | 392.48 | 386.17–402.70 |

The last median is 1.4% higher than the rewrite-only build. The ranges
overlap. Both changes address checker correctness.

## Universe gluing

In separate runs under the same conditions, two warm-up pairs and ten
alternating measured pairs checked the same 2,099 definitions. The median
went from 387.29 ms at `d5068795` to 389.18 ms with decision 0672 (+0.49%).
This controls for evaluator changes outside Cubical. The new universe
gluing examples have no equivalent accepted baseline.
[Raw milliseconds](hcomp_ms.csv)

## Equivalences and Glue

With the original three-way protocol and the same 2,099 definitions, the
medians were 388.39 ms at `297313c6`, 385.70 ms at `b18ce99b`, and 389.27 ms
with decision 0674. The last median rose 0.93% over the equivalence build.
The ranges overlap. [Raw milliseconds](glue_ms.csv)

## Strict universes

Two warm-up pairs and ten alternating measured pairs checked the same
2,099 definitions. Median times were 386.35 ms for the Glue build from
the preceding experiment and 385.33 ms with decision 0675. Their ranges
overlap (378.68–403.93 and 379.74–398.01 ms). This controls for changes
to ordinary datatype and pattern checking. [Raw milliseconds](strict_ms.csv)

## Standard library comparison

Using the same compiler and fixture, the corpus runner checked each file
with eight workers. The baseline at `4ea3a26e` accepted 1,074 of 1,187.
The rewrite change added `Data.Nat.Bounded.Base`. The import change added
`Codata.Musical.Colist`, `Conversion`, `Covec` and `Stream` under the
same namespace, for 1,079 accepted at `d5068795`. File-by-file outcome
comparison found no lost acceptances.

## Path inference

With the same two warm-up pairs and ten alternating measured pairs,
checking 2,099 definitions took a median 389.26 ms at `c2b54f2a` and
390.16 ms with decision 0676 (+0.23%). This controls for ordinary
unification. The ranges overlap. [Raw milliseconds](path_ms.csv)

## Copattern paths

The two-way protocol on 2,099 definitions measured 388.50 ms at
`62a89679` and 392.53 ms with decision 0677 (+1.04%). The latter range
was wider (382.37–403.39 ms versus 386.33–393.21 ms). The Cubical
Prelude has no accepted baseline in the preceding build.
[Raw milliseconds](pair_ms.csv)

## Transport on the two endpoint faces

With the same two-way protocol, checking 2,099 definitions took a median
388.53 ms at `e8a88778` and 388.70 ms with the Glue transport rule
before the named-line extension. [Raw milliseconds](transport_ms.csv)

The pinned Cubical corpus with eight workers accepted 2 of 1,091 at
`c2b54f2a` and 18 after the Glue transport rule. The file-by-file
comparison showed 16 new acceptances, no losses and no incomplete
checks. The other 1,073 files were rejected, including 822 stopped by
`GroupoidLaws.agda:46` in the second run.

## Groupoid laws

Ten alternating pairs after two warm-ups checked the same 2,099 definitions
in 386.77 ms at `0deb1fae` and 387.23 ms in the first GroupoidLaws build
(+0.12%). [Raw milliseconds](laws_ms.csv)

The first build accepted 19 of 1,091 Cubical modules at eight workers.
Only GroupoidLaws changed outcome relative to the Glue transport run.
810 files reached the refusal of a path into a record without eta.
The owned feature suite then found a regression in partial union level
inference. Decision 0679 narrows the face restriction to path-valued
elements and retains the previous partial union snapshots.

## Record paths without eta

With eight workers the pinned Cubical run accepted 21 of 1,091 files,
rejected 1,070 and left none incomplete. Isomorphism and
Data.Containers.Algebras were the only outcome changes from the
GroupoidLaws run. 831 files reached the path constructor in
HITs.PropositionalTruncation.Base.

## Recursive path constructors and projected paths

The same 2,099-definition control took a median 390.75 ms in the Iso
build and 387.62 ms with both changes. This checks for overhead on
ordinary code, not a Cubical speedup. [Raw milliseconds](hit_ms.csv)

The eight-worker Cubical run accepted 23 of 1,091 and rejected 1,068,
with no incomplete outcomes or internal errors. The newly accepted
modules are HITs.PropositionalTruncation.Base and Data.Sigma.Base.
No other file changed outcome.

## Local record parameters and substitution motives

The ordinary 2,099-definition control took 389.25 ms at the recursive
path constructor build and 387.30 ms after the inference changes
(medians of ten pairs). The first attempt overlapped the feature suite,
so these measurements repeat the run after the suite exited.
[Raw milliseconds](motive_ms.csv)

The eight-worker Cubical run accepted 35 of 1,091, rejected 1,056 and
left none incomplete. Twelve files changed from rejection to acceptance,
including Foundations.Equiv and Functions.Fixpoint. No file regressed.
819 checks stopped on the named implicit pattern synonym parameter in
Reflection.Base.

## Implicit labels and Glue projections

The same 2,099-definition control took a median 379.82 ms at the
motive build and 379.03 ms with implicit labels and Glue comparison.
[Raw milliseconds](glue_faces_ms.csv)

## Generated projections and Glue reconstruction

The 2,099-definition control took a median 388.47 ms in the Glue
projection build and 388.11 ms with generated projections and Glue
reconstruction. [Raw milliseconds](projections_ms.csv)

## Univalence and projected compositions

The same 2,099-definition control took a median 381.14 ms at cfafe3bf
and 381.08 ms with level inference, function transport over Glue and
neutral projections. [Raw milliseconds](neutral_ms.csv)

The eight-worker Cubical run accepted 39 of 1,091, rejected 1,052 and
left none incomplete. Relative to the 35-file run, Reflection.Base,
Foundations.StrictEquiv, Foundations.Univalence and Functions.Involution
now check, with no losses. The intermediate build exposed 33 internal
errors on projected primitives. There were none after preserving the
projection. 749 files stopped at Foundations.Transport line 219.

## Forced level maxima

The same 2,099-definition control took a median 391.13 ms at 0bb85dec
and 390.96 ms with multiple raised components and offset subtraction.
[Raw milliseconds](raised_ms.csv)

The eight-worker standard library run at 0bb85dec checked 1,079 of
1,187, rejected 108 and left none incomplete. The file names and all
outcomes agree with the qualified imports run.

## Glue transport filler

The same 2,099-definition control took a median 392.58 ms at 15a3a342
and 391.72 ms with the filler comparison. [Raw milliseconds](filler_ms.csv)

The eight-worker Cubical run accepted 41 of 1,091, rejected 1,050
and left none incomplete. Foundations.Transport and
Foundations.CartesianKanOps now check. No files regressed relative
to 0bb85dec and there were no internal errors. The next common
diagnostic was at Foundations.Path line 167 in 744 files.

## Square eta

The 2,099-definition control took a median 390.93 ms at 0dddc638
and 393.69 ms with square eta in the [first run](paths_first_ms.csv).
A repeat after the suite exited gave 390.94 ms and 391.67 ms
respectively. [Repeat milliseconds](paths_ms.csv)

The eight-worker Cubical run with square eta accepted 42 of 1,091,
rejected 1,049 and left none incomplete. Only Foundations.Path
changed outcome, from rejection to acceptance. No internal errors
were reported. 744 files reached the unsupported truncation match
in Relation.Nullary.Properties.

## Omitted Glue face

The same 2,099-definition control took a median 393.07 ms with
square eta and 390.26 ms with the omitted-face correction.
[Raw milliseconds](side_ms.csv)

## Earlier points in path endpoints

The same 2,099-definition control took a median 390.10 ms at 1685e664
and 389.17 ms with earlier point constructors in scope.
[Raw milliseconds](points_ms.csv)

The eight-worker Cubical run accepted 45 of 1,091, rejected 1,046 and
left none incomplete. The base modules for FreeGroupoid, MappingCones
and TypeQuotients now check. No files regressed relative to the square
run and there were no internal errors. The first diagnostic in 748
files was the truncation match in Relation.Nullary.Properties.

## Recursive path splits

The same 2,099-definition control took a median 390.61 ms at 70bf83e1
and 390.46 ms with recursive path splits.
[Raw milliseconds](recursive_ms.csv)

The initial implementation kept all 45 Cubical successes with no
incomplete checks or internal errors. 748 files advanced from the
unsupported split at line 100 in Relation.Nullary.Properties to a
blocked implicit argument at line 125. The owned chapter 45 recursor
now passes, bringing the matrix to 515 accepted positive cases and
416 correctly rejected negative cases, with no wrong acceptance.

## Neutral interval arguments

The 2,099-definition control took a median 391.32 ms in the recursive
path build and 389.93 ms with neutral interval arguments.
[Raw milliseconds](neutral_path_ms.csv)

The eight-worker Cubical run accepted 65 of 1,091, rejected 1,026
and left none incomplete. Twenty checks changed from rejection to
acceptance, including Relation.Nullary.Properties, Data.Nat.Properties
and Induction.WellFounded. No internal errors were reported. 709
files stopped at Data.FinData.Base line 37.

## Recursive path congruence

The 2,099-definition control took a median 381.04 ms at 33da993d
and 381.23 ms with recursive path congruence.
[Raw milliseconds](fin_ms.csv)

The eight-worker Cubical run accepted 68 of 1,091, rejected 1,023
and left none incomplete. Data.FinData.Base, Data.Vec.Base and
Data.Vec.NAry changed from rejection to acceptance. No checks
regressed or reported internal errors. 706 files stopped at
Functions.FunExtEquiv line 25.

## Quoted function universes

A standalone version of the generated nested projection test with
a quoted beta redex checked 13 definitions in both builds. The same
alternating CLI protocol, including startup, took median 11.53 ms at
055b2a4d and 11.48 ms with sort settlement. These times are too close
to infer a speed change. [Raw milliseconds](funext_ms.csv)

The eight-worker Cubical run accepted 69 of 1,091, rejected 1,022
and left none incomplete. Only Functions.FunExtEquiv changed outcome.
No internal errors occurred. 778 files stopped at Foundations.Pointed.Base
line 102. A separate standard library run at 055b2a4d verified all
1,187 outcomes against the run at 0bb85dec, with the same 1,079
accepted, 108 rejected and none incomplete.

## Path matches at point constructors

The 2,099-definition control took a median 393.87 ms at a68f2015
and 391.99 ms with point branches available for boundary checks.
[Raw milliseconds](point_ms.csv)

The eight-worker Cubical run accepted 71 of 1,091, rejected 1,020
and left none incomplete. Foundations.Pointed.Base and
Foundations.Pointed.Properties changed from rejection to acceptance.
No internal errors occurred. 776 files stopped at Foundations.HLevels
line 422.

## Occurrences under partial definitions

The 2,099-definition control took a median 389.70 ms at 9830d81f
and 390.57 ms with the extra occurrence check, a 0.2% increase.
[Raw milliseconds](occurrence_ms.csv)

All 1,091 eight-worker Cubical outcomes were unchanged, including 71
acceptances and no incomplete checks or internal errors. 776 files
moved from the retract at line 422 of Foundations.HLevels to the
mixed projection clauses at line 716.

## Mixed projection branches

The 2,099-definition control took a median 391.34 ms at 171885b4
and 393.33 ms with mixed projection branches, a 0.5% increase.
[Raw milliseconds](mixed_ms.csv)

The eight-worker Cubical run kept 71 of 1,091 accepted, 1,020
rejected and none incomplete. The common failure in Foundations.HLevels
moved from the mixed branches at line 716 to a square at line 733.

## Projected path faces

The 2,099-definition control took a median 395.74 ms at b8945b17
and 394.14 ms with projected path faces.
[Raw milliseconds](faces_ms.csv)

The eight-worker Cubical run kept 71 of 1,091 accepted, 1,020
rejected and none incomplete. The common failure in Foundations.HLevels
moved from the square at line 733 to a field argument at line 753.

## Projected neutral paths

The 2,099-definition control took a median 392.90 ms at 43454851
and 393.61 ms with projected neutral paths, a 0.2% increase.
[Raw milliseconds](projp_ms.csv)

The eight-worker Cubical run accepted 80 of 1,091, rejected 1,011
and left none incomplete. Nine files advanced to acceptance, including
Foundations.HLevels, Foundations.Powerset and HITs.TypeQuotients.
No outcomes regressed or reported internal errors. 541 files stopped
in Foundations.Equiv.Properties at line 189.

## Postponed projection families

The 2,099-definition control took a median 391.54 ms at 1082becc
and 391.90 ms with postponed projection families, a 0.1% increase.
[Raw milliseconds](postfix_ms.csv)

The eight-worker runs kept all 1,187 standard library outcomes from
055b2a4d (1,079 accepted) and all 1,091 Cubical outcomes from 1082becc
(80 accepted). Neither run reported incomplete checks or internal errors.
541 Cubical files moved from line 189 to line 195 of Equiv.Properties.

## Projected path calls

Against 36f35eca with the combined JIT changes, ten alternating
development CLI pairs after two warmups retained 195 checked
definitions in Foundations.HLevels and 2,099 in Data.Nat.Properties.
The [HLevels median](hlevels_ms.csv) changed from 229.53 to 229.61 ms
and the [standard library control](fieldeta_ms.csv) from 389.26
to 389.80 ms. Both changes were below 0.2%.

The eight-worker Cubical run kept 80 of 1,091 accepted and 1,011
rejected with no incomplete checks. Category.Base advanced from
termination of a sibling field call to a projection inverse.

## Single field inverse

The 2,099-definition control took a median 389.21 ms with projected
path calls and 392.42 ms with single field inversion, a 0.8% increase.
[Raw milliseconds](inverse_ms.csv)

The eight-worker Cubical run accepted 93 of 1,091 modules, up from
80. Twelve Categories modules and WildCat.Instances.NonWild now check.
No outcomes regressed and no checks were incomplete. 590 files now
reach the square endpoint mismatch in Equiv.Properties.

## Local generated signatures

Ten alternating CLI pairs after two warmups checked the same 50
definitions in Cubical.Functions.FunExtEquiv. Median time changed
from 178.26 ms with single field inversion to 178.65 ms with the
local signature continuation, a 0.2% increase. The second executable
also includes the concurrent Boolean lowering guard.
[Raw milliseconds](generated_ms.csv)

## Checked path conversion

Ten alternating CLI pairs after two warmups retained all 195
definitions in Cubical.Foundations.HLevels. Median time changed
from 229.12 ms at afca7227 to 228.58 ms with typed path comparison.
[Raw milliseconds](pathunit_ms.csv)

Together with the generated signature change, seven more Cubical
modules passed, including Unit.Properties and InfNat.Properties.
The eight-worker run accepted 100 of 1,091 and rejected 991, with
no incomplete checks, internal errors or regressions. 665 rejections
reach the square endpoint mismatch in Equiv.Properties.

## Projection operators

The 2,099-definition control took a median 380.55 ms at 5d385968
and 380.58 ms with projection operators on the left-hand side.
[Raw milliseconds](fieldop_ms.csv)

The eight-worker Cubical run accepted 105 of 1,091 modules and
rejected 986. Five modules advanced to acceptance including Graph.Base
and Graph.Path. No outcomes regressed or reported incomplete checks
or internal errors.

## Hidden notation arguments

The 2,099-definition control took a median 380.61 ms at 3e851cd8
and 380.50 ms with implicit and instance notation arguments.
[Raw milliseconds](hidden_ms.csv)

## Consecutive notation parts

The 2,099-definition control took a median 381.74 ms at 4031c7c8
and 383.49 ms with consecutive notation parts, a 0.5% increase.
[Raw milliseconds](adjacent_ms.csv)

## Module telescope lets

The first trial on the 2,099-definition control changed median time
from 394.87 to 396.75 ms, a 0.5% increase. After restoring the
opening-only path and checking warnings inside groups, the same
comparison against 396e68a0 changed from 383.66 to 382.01 ms.
[First trial](tele_ms.csv) · [Final comparison](telefinal_ms.csv)

## Hidden parameter labels

The 2,099-definition control took a median 394.05 ms at ee3b3714
and 396.24 ms with labelled binders, a 0.6% increase.
[Raw milliseconds](labelled_ms.csv)

## Local postulate types

The 2,099-definition control took a median 393.56 ms at 7cfba175
and 395.50 ms with local postulate type inference, a 0.5% increase.
[Raw milliseconds](assume_ms.csv)

## Let function types

The 2,099-definition control took a median 381.82 ms at c2e5a56f
and 382.54 ms with inferred let function types, a 0.2% increase.
[Raw milliseconds](letpi_ms.csv)

## Catchall clauses

The 2,099-definition control took a median 383.13 ms at 707c85b3
and 382.05 ms with clause annotations, a 0.3% decrease.
[Raw milliseconds](catchonly_ms.csv)

## Erased constructor patterns

The 2,099-definition control took a median 393.93 ms at e7c949ed
and 394.41 ms with row-local erasure, a 0.1% increase.
[Raw milliseconds](dead_ms.csv)

## Erased pattern lambdas

The 2,099-definition control took a median 388.86 ms at 0b07bd61
and 392.39 ms with pattern lambda quantities, a 0.9% increase.
[Raw milliseconds](lamerase_ms.csv)

## Erased match positions

The 2,099-definition control took a median 394.30 ms at 49e70f83
and 393.86 ms with the slot guard, a 0.1% decrease.
[Raw milliseconds](qfix_ms.csv)

## Ignored lambda attributes

The 2,099-definition control took a median 395.71 ms at 2b718d76
and 394.85 ms with ignored attribute diagnostics, a 0.2% decrease.
[Raw milliseconds](attrs_ms.csv)

## Erased modules

The 2,099-definition control took a median 385.49 ms at 9e2f773f
and 384.88 ms with module quantities, a 0.2% decrease.
[Raw milliseconds](erasemod_ms.csv)

## Erased type signatures

The 2,099-definition control took a median 393.98 ms at 165411e8
and 393.24 ms with type declaration quantities, a 0.2% decrease.
[Raw milliseconds](erasedata_ms.csv)

## Interleaved mutual blocks

The 2,099-definition control took a median 384.13 ms at 7a86077f
and 385.25 ms with the interleaved block parser, a 0.3% increase.
[Raw milliseconds](inter_ms.csv)

## Guarded record eta

The 2,099-definition control took a median 396.15 ms at 139f6ccb
and 393.61 ms after resolving automatic eta at group closure, a 0.6%
decrease. [Raw milliseconds](eta2_ms.csv)

## Unnamed variable dependencies

The 2,099-definition control took a median 394.03 ms at e26ac7bd
and 393.74 ms with unnamed variable dependencies, a 0.1% decrease.
[Raw milliseconds](gvars_ms.csv)

## Closed function transport levels

The 195-definition Cubical HLevels control took a median 230.33 ms
at 69e58a00 and 231.87 ms with closed component levels on Pi binders,
a 0.7% increase. [Raw milliseconds](pilevel_ms.csv)

## Data equality erasure

The 2,099-definition control took a median 395.45 ms at b43fa30f and
395.69 ms with the primitive dispatch change, a 0.1% increase.
This control measures unrelated checking overhead. The newly supported
modules have no successful baseline. [Raw milliseconds](eqdata_ms.csv)

## Literal type bindings

The 2,099-definition control took a median 394.39 ms at 0e4bc83e and
394.01 ms with the revised primitive signature checks, a 0.1% decrease.
[Raw milliseconds](postbind_ms.csv)

## Anonymous where exports

The 2,099-definition control took a median 395.43 ms at 1b3e42e1
and 396.62 ms with optional where module names, a 0.3% increase.
[Raw milliseconds](anonblock_ms.csv)

## With-expression modalities

The 2,099-definition control took a median 395.81 ms at 3018c317 and
393.22 ms with annotated with-expressions, a 0.7% decrease.
[Raw milliseconds](withmod_ms.csv)

## Variable declarations

The 2,099-definition control took a median 470.00 ms at 8a1857c4 and
483.46 ms with eager declaration checks and binder annotations, a 2.9%
increase. Concurrent corpus checks and builds contributed substantial
variation. The new checks also cover declarations that have no uses.
[Raw milliseconds](annvars_ms.csv)

## Indexed constructor injectivity

The 2,099-definition control took a median 528.08 ms at 7598f71e and
502.27 ms with symbolic validation of fixed indices. Concurrent builds
and corpus checks increased variability, so the difference does not
establish a speedup. [Raw milliseconds](syminj_ms.csv)

## Dotted higher constructors

The 195-definition HLevels control took a median 246.79 ms at e26523fd
and 245.60 ms with higher point constructors hidden in dotted patterns.
Concurrent corpus work adds noise. [Raw milliseconds](forcedhit_ms.csv)

## Empty linear index patterns

The 2,099-definition control took a median 411.74 ms before and
407.91 ms after distinguishing empty certificates from missing ones.
Both executables include the dotted higher constructor check. Concurrent
corpus work adds noise. [Raw milliseconds](closedidx_ms.csv)

## Inferred recursive arguments

On the same M2 Max, compare the development checker at 28b77d01 with
the solution-closure change on the same production sources. Each pair
alternates order and asserts exact output, including the definition count.

| Source | Definitions | First pair of medians (ms) | Repeat (ms) |
| --- | ---: | ---: | ---: |
| Inferred predecessor | 514 | [32.65 → 34.73](solsteps_ms.csv) | [34.22 → 33.18](solsteps_repeat_ms.csv) |
| Data.Nat.Properties | 2,099 | [568.12 → 563.91](soltimer_ms.csv) | [411.91 → 416.85](soltimer_repeat_ms.csv) |

The first source imports Agda.Builtin.Nat and postulates
`P : Nat → Set` and `step : ∀ {n} → P (suc n) → P n`. It repeats the
following definition 512 times under distinct names.

```agda
count : ∀ {n} → P n → Nat
count {zero} p = zero
count {suc n} p = count (step p)
```

The first source used five warm-up pairs and twenty measured pairs.
The library used two and ten. The initial measurements overlapped with
corpus checks and native builds. The modest slowdown on each workload
in one run reversed in the other. These runs do not establish a speedup.

## Irrelevant constructor fields

Compare `15eb6fd5` (base15) with the
[constructor witness change](../../../decisions/0757_constructor_witnesses.md)
(irrfull). Both executables use the Dune development profile on the same
M2 Max and OxCaml 5.4.0+ox. Each pair alternates order and requires a
successful exit with identical output.

| Source | Definitions | Warm-up pairs | Measured pairs | Median wall time (ms) |
| --- | ---: | ---: | ---: | ---: |
| [Constructor patterns](fields_ms.csv) | 514 | 5 | 20 | 13.64 → 13.83 |
| [Data.Nat.Properties](irrfull_ms.csv) | 2,099 | 2 | 10 | 395.31 → 398.29 |

The first source imports Agda.Builtin.Nat and declares
`data R : Set where` with constructor `mk : Nat → .Nat → R`. It repeats
`get : R → Nat` and `get (mk n _) = n` under 512 distinct names.
Both medians rose slightly. Keep the change for the additional checked
programs, which are outside this equal-output comparison.

## Hidden arguments in local evidence

Compare the development executables at b6fbbcdd (forced) and after the
[checked contraction](../../../decisions/0760_checked_hidden_witness.md)
(implicit4) with the same M2 Max and pinned compiler. Alternate the order
of paired fresh checks and require identical output and success.

| Source | Definitions | Warm-up pairs | Measured pairs | Median elapsed ms |
| --- | ---: | ---: | ---: | ---: |
| [Dependent witnesses](evidence4_ms.csv) | 515 | 5 | 20 | 14.98 → 15.15 |
| [Data.Nat.Properties](implicit4_ms.csv) | 2,099 | 2 | 10 | 403.62 → 402.55 |

Import Agda.Builtin.Nat and Agda.Builtin.Equality. Define
`P = ∀ {k : Nat} → k ≡ k → k ≡ k` in Set, and `data R : Set where`
with `mk : .P → R`. Repeat `pack : .P → R` and `pack f = mk f` 512 times
under different names. The extra comparison costs a small amount in the
first workload. These measurements overlapped with native tests.
