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
