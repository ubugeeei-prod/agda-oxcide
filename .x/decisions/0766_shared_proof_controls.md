# Cross-check broken derivations against Agda

Extend the seven controls in [0756](0756_selfhosting_proof_controls.md)
with nine changes to the actual kernel, context, pattern and record
specifications. In particular, a checker must catch a missing variable
clause, a refinement that preserves the old value, a missing hidden-field
rewrite, and a record reconstruction that relies on disabled eta.

Some changes break a later theorem. Anchor the expected diagnostic to
that clause instead of counting intervening lines. Keep the six original
sources as explicit sandbox inputs and check them before the variants.
The reference, cached, native and projection evaluators accepted the
originals and rejected all 16 variants. In the nine new controls, pinned
Agda 2.8.0 reported seven unequal terms and two coverage errors.

## Keep the two sets of inputs identical

Move the edits and diagnostic expectations into a development-only
`Proof_control` library. The native tests and `./x oracle` now apply the
same edits to the current specifications. Use `./x oracle --proof-controls`
to run only these original and modified inputs. Run each upstream check
in a fresh directory with the source's module basename, safe checking,
without K and without interface reuse. An original must exit successfully.
A variant must exit 42 and report the required first error in that file.
Reject a missing or repeated source anchor before checking any edited text.

The targeted oracle confirmed all six originals and 16 edits. The adjacent
Agda model proves that finding a line in a list of match bits is equivalent
to a unique match at that position. It leaves string comparison and the
implementation of source replacement to the native tests.
