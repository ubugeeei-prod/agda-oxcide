# Check erasure in inferred metavariable solutions

Agda 2.8.0 checks quantity during occurrence checking. A metavariable
created at run time cannot be solved by an erased definition,
constructor, or projection at a run-time position. The type that
determines the solution can mention those names, since the type itself
is checked at compile time.

Record the creation mode of each typed metavariable obligation and
inspect its solution during settlement. Follow the type telescope to
skip arguments and constructor fields bound with quantity zero. A
lambda uses its expected function type, and a function type's erased
domain is likewise exempt. If a solution is blocked, retry its
erasure check after inference or once the group has installed the
remaining definitions.

`Issue3855OccursErasedDefinition.agda` and `Issue4727.agda` used to
pass in agx. Both checkers now reject them with `MetaErasedSolution`.
The local cases cover explicit and implicit metavariables, lambdas,
function types, constructors with parameters, and a blocked solution
that either retains or computes away the erased name.

Creating implicit evidence in the binder's quantity also lets
`Issue5058.agda` check its first definition. The second definition
still fails, now at the location Agda reports.

[Metavariable and standard-library measurements](../bench/history/2026_12_12_inferred_solution_erasure/README.md)

The check covers metavariables introduced with a type obligation.
Agda also tracks quantity while solving its core equations and can
report a weak occurrence as an unsolved constraint instead of a direct
erasure error.
