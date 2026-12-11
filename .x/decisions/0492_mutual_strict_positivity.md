# Check strict positivity over the whole mutual group

agx accepted a proof of the empty type under `--safe`. Each datatype was
checked when its constructors were complete, and only occurrences of
itself and of datatypes still waiting for their definitions counted. A
negative occurrence of a datatype that was already defined was never
inspected. Neither was one through a function of the group:

```agda
data Left : Set
data Right : Set
data Left where
  left : Right → Left
data Right where
  right : (Left → ⊥) → Right   -- Left is defined, so nothing was checked
```

The same gap held for an explicit `mutual` block, for records of the
group, and for `F : Set; data D where c : (F → ⊥) → D; F = D`. Pinned Agda
2.8.0 rejects all of them with NotStrictlyPositive.

## Decision

Positivity is checked once per mutual group, as Agda does. A group is the
span of declarations from the first global created after the previous
group closed until nothing is open: no pending signature or forward
declaration, no mutual header, no enclosing `where` or `let` block, and
no enclosing module or record prefix that set open declarations aside.
Agda also keeps such a group open across a nested module, and so does
agx. A completed datatype or record only records its parameter
positivity and joins the group. The group is checked when the last
datatype, record, or function of the group is completed, and once more
at the end of the file.

The check builds the occurrence graph lazily from the datatypes of the
group. An edge X → Y says that X occurs in a constructor field of Y or in
a clause of the function Y. Nodes are the datatypes and records of the
group and every function the group created, including `with` and `where`
helpers, so a definition that unfolds to a datatype is followed. Following
the definitions backwards from the datatypes reaches every node of every
cycle through them. An occurrence is strictly positive when it is not left
of an arrow, not in an argument of a bound variable, a function, a
metavariable or a non-positive datatype parameter, not under a projection,
and not in a sort. Constructor arguments keep their position, as in Agda.
Tarjan's algorithm with an explicit stack finds the strongly connected
components. A datatype is rejected when its component holds an edge that
is not strictly positive, which is exactly when a path from it back to
itself passes such an edge. The work is linear in the scanned terms and
charged to the core step budget.

The diagnostic names the first datatype of the group in source order and
the cycle from it through the offending edge, as Agda's first
NotStrictlyPositive message does:

```text
Left is not strictly positive, because it occurs to the left of an arrow
in the type of the constructor right in the definition of Right, which
occurs in the type of the constructor left in the definition of Left
```

A clause is reported as "in a clause"; agx compiles clauses into a case
tree and no longer knows their numbers. The location is the constructor
type that holds the offending occurrence.

Occurrences of datatypes still waiting for their definition are no longer
rejected at once. A negative occurrence that lies on no cycle, such as
`ask : (Answer → ⊥) → Ask` with `Answer` defined later, is now accepted,
as in Agda.

## Recursive records need an inductivity directive

agx accepted `record Chain : Set where field next : Maybe Chain`. Pinned
Agda rejects a record that is recursive without `inductive` or
`coinductive` (RecursiveRecordNeedsInductivity). The occurrence graph of
the group decides recursion: a record is recursive when its component has
more than one node or an edge to itself, so recursion through another
datatype or record of the group counts, as in Agda. The check runs after
the positivity check, so a non-positive record reports positivity first,
as Agda does. agx still rejects `coinductive` as unsupported.

## Remaining differences

The checker is conservative where Agda is more precise. Agda computes the
polarity of each argument of a function and of each parameter of a
datatype in the group through argument nodes; agx treats every argument
of a function, and every argument of a datatype parameter not already
known to be strictly positive, as not strictly positive. Parameter
positivity is still computed per datatype when it is completed, so a
parameter that flows into a datatype of the group that is defined later
counts as non-positive. Such definitions are rejected, never accepted.
Occurrences under `∞` (guarded positivity) are not modelled.
The default eta-equality of a record is still decided when its fields
are complete, from direct recursion only, so an `inductive` record that is
recursive only through another definition of its group keeps eta.

The rule is the one [0444](0444_mutual_positivity_cycles.md) states and
proves for its model: reject exactly the non-strictly-positive edges inside
a strongly connected component, independently of the order in which the
definitions were completed.

## Evidence

The seven `group_*.agda` modules in `.x/fixtures/owned/rejected/positivity/`
are rejected by pinned Agda with NotStrictlyPositive, which `./x oracle`
confirms, and by agx with the diagnostics in
`.x/fixtures/.snap/rejected_positivity.snap`. Each names the same first
datatype as Agda's first message. `.x/fixtures/owned/positivity_accepted.agda`
is accepted by both. The unit tests also cover IR universes, a negative
occurrence off every cycle, and modules between a forward declaration and
its definition. The earlier single-datatype positivity fixtures keep their
rejections; their snapshot changes only in wording.

`recursive_self.agda` and `recursive_group.agda` in
`.x/fixtures/owned/rejected/inductivity/` are rejected with
RecursiveRecordNeedsInductivity by the oracle and by agx, and
`.x/fixtures/owned/inductivity_declared.agda` is accepted by both.

## Corpus regression

Both fixes were run over the standard library and agda-categories with
`./x corpus --fixture <name> --jobs 16` on a Linux testbox. The working tree
held the two fix commits, since landed as `7419ee6b` and `94d53dad`, on top
of `562bce87`. Every check completed. The standard library accepted 792 of
1,187 modules and agda-categories 152 of 502. Against the
[b9fc2ca snapshot](../bench/history/2026_12_11_fixture_compatibility_b9fc2ca/README.md),
which accepted 721 and 117, no module that was accepted there is rejected
now. The added acceptances come from other commits on `main` since then.

No module is newly rejected for positivity or for a recursive record without
a directive. Four standard library modules still stop at
`Data/W/Indexed.agda:23:11`, where `W` occurs in an argument of the function
`Subtrees`. agx rejected them before this change too. Agda accepts them
because it computes the polarity of each argument of a function, which agx
does not model (see Remaining differences). `Data.Record` was rejected
because `Signature` was "not strictly positive". The occurrence of `Record`
to the left of an arrow in `Signature` lies on no cycle, so it now passes
positivity, as it does in Agda, and stops at an unsolved metavariable on
line 164. The pinned conformance expectation is updated to that diagnostic.
