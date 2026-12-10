# 0233 Open modules within a function telescope

Lower a parenthesized module opening to a scoped declaration in a dependent
function type. The opened names enter scope after the opening and remain
available to later binders. The opening takes no function argument.

Reaching the definitions behind this syntax exposed a nested import that
retried an enclosing signature's pending equations using the wrong token
stream. Each module now owns its pending-equation queue and source origin
while it checks. Restore the enclosing queue and origin when it finishes,
and require its own equations to be resolved before exporting its interface.

The tests cover a parameterized opening with import directives, lexical
scope, an absent module, and a caller's unresolved equation across a
local import. Agda 2.8.0 and `agx check` accept the colocated opening example.

[Corpus and timing results](../bench/history/2026_12_11_function_telescope_openings/README.md)
