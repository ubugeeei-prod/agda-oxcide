# Scope let blocks inside module telescopes

Keep a parenthesized let as one group so its signatures and fixities
apply to the following definitions. In both file headers and nested
modules, use ordinary nonrecursive let checking and retain the inner
scope for the following parameters and body. Keep groups consisting
only of openings on the existing opening path. Other than openings,
only fixities, signatures and clauses are supported here. Local
definitions add neither arguments to module applications nor exports.

Agda 2.8.0 and agx agree on dependent later parameters, a second
let, and rejection of a leaked name, self-reference, a mistyped body
and a missing definition. Both warn about a fixity with no local
declaration. The telescope and mixfix chapters now pass their last
positive cases. The datatype telescope rejection stays in place.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#module-telescope-lets)
