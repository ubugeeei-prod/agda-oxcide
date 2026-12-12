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

## Exercise rejection as well as acceptance

Add 84 unchanged upstream failures selected for safety checks (11),
strict positivity (23), and termination or guardedness (50). Include the
source position and the rule-specific diagnostic in each agx expectation.
Keep the declared supporting modules and the upstream flags, including
`--no-double-check` where the upstream test specifies it. The original
copattern and with-clause functions can appear as generated helpers in
agx diagnostics. Check the local name there and the upstream error code
in the original source.

All 278 rejection rules passed in their Dune sandboxes. The Agda 2.8.0
oracle independently rejected the same 278 files with the expected errors.

Seven more cases import the upstream prelude, including three that use
reflection. Declare the full dependency closure for each entry so the
sandbox and oracle see exactly the same source inputs. Both checks passed
all 285 rejection cases after adding these imports.
