# Use a local generated signature before checking its projected clauses

In Cubical.Data.Unit.Properties the use of a local equivalence in
`ua e` determines the types needed to quote both functions. Follow
the order for written local copatterns when the final operation of
the final declaration defines the only pending local name by
projections and quotation has withheld syntax.

Give this operation a distinct terminal continuation. Nested TC
computations and earlier operations cannot run it. Introduce the name
once, isolate the generated clause callbacks during the use, then
check all clauses and the ordinary obligations. Keep the original
context and representability requirements for replay.

Agda 2.8.0 and agx both infer the identity at a locally determined
natural number type and reject a numeric literal in its place. The
3,000-case reflection differential still agrees. Unit.Properties
advances to comparing paths at line 104.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#local-generated-signatures)
