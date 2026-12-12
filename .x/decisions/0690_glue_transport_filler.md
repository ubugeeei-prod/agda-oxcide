# Compare the image and side of a Glue transport filler

Use the eliminated case of Agda 2.8.0's
[doGlueKanOp and mkGComp](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Primitive/Cubical/Glue.hs).
Let ψ be the transport extent and φ the line of Glue faces. Require
φ at zero to be total, the universal face of φ to equal ψ, and φ at
one to equal ψ ∨ ~ ψ. Check the final Glue parameters against the
reconstruction. Leave other shapes to ordinary conversion.

The first composition starts at the transported image of the input.
On ψ it forwards the image at the running point. On ~ ψ it keeps the
start. The second composition starts at the first result. On ψ the
partial fibre is total, so the side is the input and the outer wall
is constant at the first result. On ~ ψ the partial fibre is empty.
The centre of the final equivalence fibre supplies the side and the
path for the outer wall. Check each wall at a fresh interval variable.
An undecided face cannot establish equality.

Check both composition levels in the same trial. Postpone the whole
comparison when a level waits for inference, and roll back assignments
if any wall fails. Agda 2.8.0 and agx accept the identity equivalence
example and reject inserting an arbitrary loop into either wall, even
though both ends still agree.

The pinned Transport module checks all 44 definitions. The downstream
consumers now share a short diagnostic in Path, so keep it directly in
the conformance cases. The previous snapshots are no longer needed.
The [measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#glue-transport-filler)
include the full Cubical run.
