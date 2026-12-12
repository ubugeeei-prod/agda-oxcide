# Keep an unannotated Glue side from fixing its own domain

In the identity Glue example from 0690, Agda 2.8.0 rejects
`prim^glue (λ _ → n) n` with unsolved constraints, even at an expected
Glue type. Filling the six hidden arguments from that type as in
0686 made agx accept it. Send unannotated lambdas through ordinary
argument inference so the unresolved face prevents acceptance.
A written system names the faces, and a named partial element can
carry its extent in its signature. Keep the expected-type support for
these cases. Restricting it to written systems alone incorrectly
rejected the named partial element.

The native test checks all three cases against the observed Agda
verdicts. Both pinned downstream checks still reach the truncation
eliminator. agx reports an unsupported blocked formula for the
unannotated side. Matching Agda's full unsolved constraint report
remains open. [Control timings](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#omitted-glue-face)
