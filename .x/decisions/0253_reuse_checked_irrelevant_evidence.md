# 0253 Reuse checked evidence for irrelevant underscores

An irrelevant argument needs a checked witness. An underscore in that
position may acquire its witness when conversion compares it with
another application of the same function. Agda's
`compareIrrelevant` similarly attempts assignment to a metavariable
created in an irrelevant position. [Agda 2.8.0 conversion source](https://github.com/agda/agda/blob/v2.8.0/src/full/Agda/TypeChecking/Conversion.hs#L1044-L1086)

Keep explicitly checked witnesses under the existing erased head.
Conversion still treats erased values as equal. In solving mode it can
assign the opposite witness to a marked underscore using the normal
scope and occurrence checks. If there is no available witness or the
assignment cannot be made, the underscore remains subject to the
ordinary unsolved-metavariable check. Display uses the existing erased
spelling.

The checked witness demonstrates an underscore on a stuck application,
equality with distinct checked witnesses, and independent reduction.
The negative test supplies no witness and remains an error.

[Corpus and timing results](../bench/history/2026_12_11_irrelevant_evidence/README.md)
