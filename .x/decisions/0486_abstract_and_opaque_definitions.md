# Seal abstract and opaque definitions by withholding their clauses

agx refused every `abstract` and `opaque` block as unsupported. It now
checks both, following the upstream rules in
`Agda.TypeChecking.Opacity.isAccessibleDef` and the user manual pages
`abstract-definitions` and `opaque-definitions`.

## Who sees through a sealed definition

The session records a seal for each abstract or opaque definition:

- `Abstract_in m`: a function, datatype, or record declared in an `abstract`
  block of module `m`, or declared while the clauses of such a definition are
  checked (`where` helpers, pattern-matching lambdas, `with` functions).
  Upstream's `treatAbstractly'` makes it transparent to the clauses of
  abstract definitions whose current module is `m` or a submodule of `m`.
  Anonymous modules and unnamed `where` blocks keep the qualifier of their
  parent, which matches upstream's `dropAnon`. A named `where` module is a
  submodule. An `abstract` block does not reach into a `module` declaration.
  Record projections stay transparent, as upstream decided in issue 2682.
- `Opaque_in b`: a function declared in opaque block `b`, or in the clauses
  of such a function. Data and record declarations in an opaque block stay
  transparent. Each block stores the set of blocks it unfolds: itself, the
  set of its parent block, and the set of the block of every name in its
  `unfolding` clauses. This is upstream's `computeClosure` over block
  identities instead of names. Since an `unfolding` clause names a block that
  is already closed, each set is final when its block opens. A name that is
  a module-application copy unfolds the block of its original, like
  upstream's back-copies. A transparent name unfolds nothing; upstream warns
  (`UnfoldTransparentName`). The session records each copy that applying a
  module makes, and only those are followed to their original. The first
  version followed any function whose body was an application of a defined
  name, so `alias = secret` in an `unfolding` clause unfolded `secret`, which
  pinned Agda rejects.

The clauses of a sealed definition are checked in its own scope: the
abstract scope of the current module, or the unfolding set of its block.
Type signatures are checked in the scope around them, which is concrete at
the top level. So signatures never unfold a sealed name, even inside the
block (`ch20/ex09`, `ch21/ex15`). An abstract data or record declaration
is checked whole in the abstract scope, its signature included, as
upstream's `inConcreteOrAbstractMode` does. A datatype in an opaque block
stays transparent and is checked in the scope around it. Termination
checking discloses the functions of the group it checks.

## Representation: withhold, do not ask

Evaluation and conversion are hot paths, so they do not consult the scope.
Switching scope discloses and withholds definitions instead:

- A sealed function withholds its case tree. Its applications evaluate as
  an undefined function's do: `VBlocked (f, spine, undefined f)`. When the
  scope later discloses the tree, `force` already reruns such a match. So
  a type evaluated in a signature reduces when a body that may unfold it is
  checked against it.
- `Core.global.sealed` marks a withheld definition. Conversion treats the
  blocker of a sealed function as rigid (`Unify.settled`). Two sealed
  applications agree only by their arguments, and a sealed application never
  equals anything else. Without this, an equation such as `secret = 0`
  would be postponed and could be retried after a later scope disclosed
  `secret`.
- A sealed datatype keeps its constructors, so coverage cannot treat it as
  empty. Its eta-equality is withheld. A constructor whose datatype is sealed
  is not in scope as a term (upstream's `Constructor c is abstract, thus, not
  in scope here`), and a split on a sealed datatype is refused. Positivity
  checking treats a sealed datatype as an unknown operator, as upstream
  erases its occurrences (`defArgOccurrences = []`).

The session lists the seals currently disclosed. Leaving a scope withholds
them again, and every declaration step conceals what a new seal shows in
the concrete scope. A concrete scope costs one empty-list test per step. A
scope switch iterates over the seals of the session. `Check.Hir.definition`
reports the withheld tree, so lowering compiles sealed functions.

## Signatures

Upstream freezes the metavariables of an abstract or opaque signature
(`whenAbstractFreezeMetasAfter`). agx rejects a sealed signature that leaves
a metavariable unsolved, and a sealed definition without a signature, with
upstream's `Missing type signature for abstract definition x.` Like
upstream's fix for issue 7856, a type signature in an opaque block does not
make what it declares opaque.

## Evidence

All 15 accept cases of `ch20_abstractdefinitions` and
`ch21_opaquedefinitions` now pass. Every reject case stays rejected, for the
documented reason except for the four `-Werror` cases, which still fail on
the unsupported option. Unit tests in `declarations_test.ml` cover the
scope rules, sealed conversion against metavariables, hidden constructors,
splits and eta, sealed `where` helpers, termination through seals, missing
signatures, transitive unfolding, and imported seals.

[`0485_sealed_definitions`](0485_sealed_definitions.md) states the
visibility rule as an Agda specification, `SealedDefinitions` in
`agda-oxcide/semantics/core/eval.agda`. It proves that conversion outside a
scope never depends on a body hidden there. That is a specification proof
of the rule. It does not prove that this implementation refines it.

## Open questions

- `-Werror` and the warnings `UselessAbstract`, `UselessOpaque`,
  `UnfoldTransparentName`, and `NotAffectedByOpaque` are not implemented.
- Copattern definitions of an abstract record outside its scope are not
  compared with upstream.
