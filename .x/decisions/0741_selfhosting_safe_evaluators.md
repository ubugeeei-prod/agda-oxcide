# Check safe specifications with every evaluator

Run the same discovered set of colocated specifications through the
reference, cached, native and projection evaluators in `@@self`. Require
`--safe` at the command boundary, so a missing pragma cannot silently
relax the checker. Keep the existing source audit and upstream Agda check.
Use a single sandbox and run the modes sequentially because each invocation
already distributes files across domains.

All four invocations produced identical check summaries for 134 files.
Agda 2.8.0 also checked all 134 with `--safe --without-K` and proof reuse
disabled. The verifier test exercises the generated commands on a small
processor and development inventory.

This measures acceptance of the same proofs. An evaluator can fall back
to reference reduction, so acceptance alone does not establish which
specializations ran or prove refinement of the OxCaml implementation.
