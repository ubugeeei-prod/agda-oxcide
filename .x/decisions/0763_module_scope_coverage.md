# Check the scope of names copied through modules

The [branch report](../bench/history/2026_12_12_branch_coverage_5035c396/coverage.json)
recorded 176 of 203 outcomes in `applied_modules.ml` and 150 of 161 in
`imports.ml`. Choose source-level tests that distinguish a name's
availability from its use in a particular context.

Agda 2.8.0 and agx both accept a syntax declaration copied through an
erased alias and a second ordinary alias in an erased definition. Both
reject a run-time use. An erased parameterized alias behaves the same way
after ordinary and instance application. An irrelevant member passed to a
function with an irrelevant parameter computes as expected, and the same
member cannot supply a relevant result.

The native applied module suite passed 23 cases and the module system
differential test. Exact spelling of qualified identifiers in diagnostic
messages remains open. The tests check the reason for rejection.

## Public projection overloads

Agda 2.8.0 accepts three different record projections named `get` in a
public opening. The checker rejected the third because the first two
were already grouped as an ambiguous name. Permit a group of projections
on either side of a public opening. Preserve all candidates for resolution
by the receiver type. An ordinary definition still conflicts with this
group. Keep the public check separate from the rule for replacing an
existing binding when overlaying a scope.

The native imports suite passed 33 cases, including reopening a projection
after a grouped export. See the [paired controls](../bench/history/2026_12_12_module_scope/README.md).

## Instance module application

Read the parameter count from the declared section for both ordinary and
instance applications. Keep the member-based fallback for modules without
a declared telescope. A nested member can have extra parameters which
must keep their original visibility.

When `Parent (n : ℕ)` exported only `Deep (m : ℕ)` with `y = m`,
`module Inst = Parent {{...}}` used to take `m` as the instance. With 2
in scope as an instance, agx accepted `refl` for `Inst.Deep.y 7 ≡ 2`.
Agda 2.8.0 rejects it and accepts the equality to 7. Both now agree, and
both reject applying a parameterless parent to `{{...}}`. The native
suite passed 25 cases plus the module system differential test.

## Repeated imports

Agda 2.8.0 and agx accept repeated imports of the same converter module
and reject a conflicting import for `FROMNAT` and `FROMSTRING`. They warn
on a repeated module in `using` and reject repeats in `hiding`, listing
modules before ordinary names. The native imports suite passed 35 cases.
