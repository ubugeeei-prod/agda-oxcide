# Read let openings in module telescopes

`Tactic.RingSolver.NonReflective` opens its ring between the parameters
of the module header:

```agda
module Tactic.RingSolver.NonReflective
  {ℓ₁ ℓ₂} (ring : AlmostCommutativeRing ℓ₁ ℓ₂)
  (let open AlmostCommutativeRing ring)
  where
```

`(open M e)` is the short form of the same telescope binding, and agx
already keeps it as a local declaration that opens `M` for the rest of the
telescope and the body. A module telescope now reads `(let …)` as a layout
block of such openings and keeps each one in place. Other declarations in
the block are refused with the existing `expected a module opening in the
telescope` diagnostic, so no definition can join the module's contents
through its telescope. Parameter telescopes stop before `(let`, so the
module telescope sees it.

Upstream Agda gives the two forms the same scope: names from the opened
module are visible in later parameters and in the body and are not
exported. agx reports `not in scope` for the same qualified use. Parser
cases cover two openings in one block and both refused forms, and the
colocated safe Agda example checks with upstream Agda and agx. The
standard-library module now stops at an unsupported module application
at line 54.
