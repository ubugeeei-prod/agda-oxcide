# Check positivity on upstream's occurrence graph

The proof lane compared agx with pinned Agda 2.8.0 on 1,500 generated mutual
blocks (seed 2, [0572](0572_positivity_differential.md)). agx accepted 4
blocks that Agda rejects and rejected 102 that Agda accepts. agx tracked
only whether a datatype reaches itself, and summarised each datatype
parameter as strictly positive or not. Upstream
(`Agda.TypeChecking.Positivity`) works on a graph with more structure, and
the divergences come from that structure:

- **Argument nodes.** The graph has a node for every argument of every
  member of the mutual block. An occurrence of `D x` anywhere in the block,
  including in another member or a function, adds an edge from what occurs
  in `x` to `D`'s argument node. That node has edges to `D` labelled by how
  the parameter occurs in `D`. In

  ```agda
  data D (A : Set) : Set
  data E : Set
  data D A where c : (A → ⊥) → D A
  data E where e : D (D ℕ) → E
  ```

  `D` occurs in the first argument of `D` in `E`, and that argument occurs
  negatively in `D`, so the walk `D → D.0 → D` is negative. Agda rejects the
  block; agx accepted it. No value of `D` is negative here, so this is a
  parity gap rather than a paradox, but agx must not accept what Agda
  rejects.
- **Six occurrences.** Edges carry upstream's `Occurrence` semiring:
  `Mixed`, `JustNeg`, `JustPos`, `StrictPos`, `GuardPos`, and `Unused`.
  An argument used nowhere is `Unused`, so `data D (A : Set) where
  c : D (D A → ℕ) → D A` is accepted. A negative argument of a negative
  argument is positive but not strictly.
- **Arguments of functions.** Upstream stores how each argument of every
  definition occurs, functions included. It reads the stored value when an
  occurrence passes through a definition outside the block. `Const X = ℕ`
  ignores its argument, so `G = Const (Box D)` adds nothing.
- **Normal constructor types.** Upstream normalises a constructor's field
  types before it computes their occurrences, so `Sel true D` with
  `Sel true X = X` is `D`. It does not unfold the functions of the current
  block, whose termination is not yet confirmed: in
  `mutual data D where c : H true → D; H true = D; H false = D → ⊥`, the
  occurrence passes through `H`'s clauses and is rejected.

## Implementation

`Positivity.close` builds the graph of the group. Scanning a definition
follows upstream's `computeOccurrences` and `computeEdges`:

- An argument of a member switches the target to that member's argument
  node. An argument of anything else multiplies the label by the stored
  occurrence.
- A constructor keeps its arguments strictly positive. A projection keeps
  its record value strictly positive and drops the record parameters, as
  upstream's projection eliminations do.
- A postulate, an abstract definition outside its scope, and a function
  without clauses use their arguments in `Mixed` ways. `∞` guards its
  second argument.
- A function is read through its case tree. A split on an argument other
  than an eta record is a proper match (`Mixed`). The variables bound by a
  split stand for the argument they came from. A `Bound` value occurs where
  its variable does. A body that is a function takes the remaining
  arguments of the type.

The group holds its datatypes and records, and the functions created while
it was open that are linked to them by mentions in either direction.
Upstream's block also holds functions that mention nothing of the group;
they lie on no walk through a datatype, so they cannot change a verdict.
A function created before the group's first datatype belongs to the group
only if its definition mentions something newer, which shows that it was
defined after that datatype was declared. Globals created by checking an
imported module no longer count as created while the group was open. While
the constructor types are normalised, the group's functions are withheld as
an abstract definition's clauses are, so they do not unfold.

The label of a set of walks is the sum of the products of their edges. For
each member a backward search labels the nodes with the walks from them to
the member. A label only grows, and it can grow at most four times, so a
search is linear in the edges it reaches. The walks from an argument node
give the stored occurrence of that argument. When the non-empty walks from
a datatype back to itself are not strictly positive, the datatype is
rejected. For a record, any such walk makes it recursive, so it must be
declared `inductive` or `coinductive`. The error names a shortest walk
through an edge that is not strictly positive, in upstream's wording.
Clause numbers are not available from a case tree, so the text omits "in
the nth clause". The location remains the constructor type that holds the
bad occurrence.

A function outside any group gets its stored occurrences when an occurrence
first needs them. Tarjan's algorithm, with an explicit stack, finds the
strongly connected components of the functions it mentions, and each
component is solved as a block of its own, in dependency order. Upstream
uses the declared mutual block instead. A component is the smallest block
that can hold the same definitions, and a larger block can only add walks,
so agx can accept more here but not less. The lookup is lazy: an argument
whose subterm mentions nothing the graph tracks never asks for the
function's occurrences.

Every step charges the core's fuel, so a large graph ends with the usual
resource limit rather than a positivity error. The occurrences live in
`Session.occurrences`, which is copied with the session.
`datatype.positive` keeps the strictly-positive summary for the HIR dump.
Unify keeps its own polarity computation
([0545](0545_recursive_and_solved_polarity.md)) and does not read the
stored occurrences.

## Evidence

The table counts generated blocks that agx and pinned Agda 2.8.0 decide
differently: AP is accepted by agx and rejected by Agda for positivity; PA
is the reverse.

| Seed, cases | Before AP | Before PA | After AP | After PA |
| --- | ---: | ---: | ---: | ---: |
| 2, 1,500 | 4 | 102 | 0 | 0 |
| 3, 6,000 | 52 | 400 | 0 | 0 |

The differential test in `positivity_test.ml` now expects Agda's verdict on
every case of seed 2. Unit tests pin each class above against Agda 2.8.0,
with upstream's wording. They also check the semiring laws on all 216
triples. Seed 1 (400 cases from an earlier generator) agrees except for 25
blocks where agx reports a termination error first and Agda reports a
positivity error. This change does not affect that order. The owned
fixtures add `positivity_occurrences` (accepted) and four rejected modules.

The pinned corpus on one testbox (`--jobs 28`, release builds of
`456012b8` with and without the change) loses no module. The standard
library goes from 967 to 971 of 1,187 accepted: `Codata.Musical.M.Indexed`,
`Data.Container.Indexed`, `Data.Container.Indexed.Fixpoints.Guarded`, and
`Data.W.Indexed` now check. agda-categories
`Categories.Theory.Lawvere.Instance.Identity` changes from a timeout to
accepted; no other module changes outcome.

The check costs 0.3% to 1.2% more instructions on five standard-library
and agda-categories workloads
([measurements](../bench/history/2026_12_12_positivity_occurrence_graph/README.md)).

## Open questions

- Upstream counts a sized first index as a parameter (`sizeIndex`); agx
  treats it as an index.
- Polarity annotations on parameters (`--polarity`) and `POLARITY` pragmas
  are not read; such arguments are `Mixed`.
- A copy made by applying a module is a function in agx and a datatype
  upstream, so it does not guard its arguments.
- agx stores a constructor type after evaluating it, so a function of the
  group whose clauses precede the datatype's definition is already unfolded
  there. `data D : Set; H : Bool → Set; H true = D; H false = D → ⊥;
  data D where c : H true → D` is accepted; Agda rejects it. Keeping the
  written type belongs to datatype elaboration.
- The `Semiring` section of `positivity.agda` states `plus` and `times`
  as `positivity.ml` writes them, proves the semiring laws, and proves that
  the sum over walks is bad exactly when some walk is. These are
  specification proofs about the semiring. They do not cover how edges
  are read off constructor types, so they are not a refinement proof of
  the graph search.
