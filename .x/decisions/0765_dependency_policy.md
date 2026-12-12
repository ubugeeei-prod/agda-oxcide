# Isolate the Dune dependency policy

Keep file discovery and the Dune subprocess in the verifier. Move library
resolution and report checking to `agx-dev.dependency_policy`, which accepts a
reader and returns checked declarations before the verifier asks Dune for a
report. Both authored and resolved external dependencies use one permission
check. Internal dependencies still require an owned library. The production
I/O audit uses the same development directory classification.

Move the existing layer proofs beside the policy and re-export them from
`verify.agda`. These prove properties of the abstract layer relation.
The executable tests check Dune syntax, directory scope and name resolution.

## Verification

- The six policy cases and existing verifier tests passed with
  `dune build -j 2 @.x/verify/runtest @.x/verify/fmt`. The verifier also
  accepted the workspace's actual `dune describe external-lib-deps` report.
- Agda 2.8.0 and all four agx evaluators checked both safe specifications.
- Against `a32491f9`, the feature and both upstream rule sets were byte
  identical. The generated self-check gained exactly one input,
  `dependency_policy.agda`. The I/O audit inputs were unchanged.

Use one fold over the files and nested stanzas to collect declarations.
Prepending each declaration preserves the previous reverse discovery order,
including which failure the user sees first. A seventh test covers this
ordering with multiple invalid dependencies in two files.
