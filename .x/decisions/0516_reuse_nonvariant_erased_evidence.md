# Reuse erased evidence from an unused stuck-call argument

The new comparison of stuck calls skipped arguments with nonvariant polarity.
An omitted irrelevant argument in `IrrelevantEvidence.inherit` then stayed
unsolved even though the other side of the equality supplied a checked
witness. Agda 2.8.0 accepts the specification.
[Stuck-call comparison](0514_stuck_call_arguments.md)

Still omit conversion of an unused argument. During solving, if both values
are erased applications, pass their witnesses to the existing evidence
reuse check. That check can solve an irrelevant goal only with evidence
admitted by its scope. Ordinary nonvariant arguments still leave holes
unsolved, and conversion without solving skips this evidence reuse.

Before this correction, agx rejected
`agda-oxcide/semantics/elab/metas.agda` at the underscore in
`IrrelevantEvidence.inherit`. After the correction it checks all 67
definitions. The owned `nonvariant_argument.agda` fixture still rejects its
unsolved ordinary argument.

Both builds check 2,099 definitions in the pinned `Data.Nat.Properties`.
Across eleven alternating pairs on Darwin arm64, median retired instructions
were 2,926.5 million before and 2,926.7 million after. Median peak RSS was
86.8 MiB before and 86.7 MiB after.
[Raw samples](../bench/history/2026_12_11_nonvariant_evidence/nat_properties_samples.csv)
