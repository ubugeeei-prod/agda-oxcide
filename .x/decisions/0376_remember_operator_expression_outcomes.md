# Remember expression outcomes while resolving operators

The operator resolver backtracks over candidates that share a first part
and over where a hole ends. A standard-library reasoning chain whose steps
end with either `⟩` or `⟨` made it parse the same suffix again at every
step. The step count grew exponentially with the chain length, and one
chain took 73% of the resolver steps of a `Data.Nat.Properties` check.

Within one pass, the outcome of parsing an expression depends only on the
starting token, the floor, and the awaited part. The resolver now records
that outcome: the tree and next position, or the failure. It also records
the furthest failure position and whether a delimiter collision was seen
inside, and replays both on reuse. Errors report the same position, and
the collision still triggers the second pass, which starts with an empty
record because it reads delimiters differently.

Every reuse costs one step, so the step budget still bounds the work. A
pass never takes more steps than before. Sequences that resolved before
produce the same tree. A sequence that previously exhausted its budget can
now resolve. Resource exhaustion and parse failure remain distinct.

Alternatives considered: limiting the fallback that lets a hole consume
the awaited part would change which programs parse. A full chart parser
would replace the resolver and its proofs of the grammar's forms. The
record stores only the entries a pass creates, and pass size is bounded by
the step budget.

[Measurements](../bench/history/2026_12_11_mixfix_hole_outcomes/README.md)
