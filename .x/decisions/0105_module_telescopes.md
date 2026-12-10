# 0105: Patterns and openings in a module's telescope

## Decision

A parameter of a module may be a pattern, `((a , b) : T)`, and may name the
whole value as well, `(p@(a , b) : T)`. The value must be of a record type
with eta-equality, as for a pattern binder in a function type (decision
0080); the names of the pattern are definitions inside the module and are
neither in scope after it nor among what it exports. The second form is
accepted in function types too.

Between parameters, `(open M e)` opens a module for the parameters after it
and for the body. What it brings into scope is not exported either. The same
holds for the telescope of a file's header.

A parameter written without a type, as `{e}`, may get its type from the
module's body. What the telescope leaves open is due when the module ends,
as upstream has it, and not when the telescope does.

A declaration in the telescope of anything other than a module is refused.

## Rationale

`module _ … (distrib@(distribˡ , distribʳ) : _◦_ DistributesOver _∙_) where`
in `Algebra.Consequences.Setoid` and
`module Congruence … (_≈_ : Rel A ℓ) (open Definitions _≈_) (cong : …) where`
in `Algebra.Consequences.Base` each stood before about two hundred modules
of the standard library fixture. Both are the existing mechanisms in a new
place: a pattern binder makes local definitions that project the bound
value, and an opening applies a module to arguments (decision 0097).

The scope a module's parameters are bound in was the scope around the
module, restored only for the body. Names made by a pattern or an opening
in the telescope would have stayed in scope after the module, so the scope
is now restored after the telescope's effects as well.

## Evidence

Named cases in `binders_test` and `declarations_test`: both forms of
pattern parameter used from outside the module, the names not in scope
after it and not exported; an opening in a telescope used by a later
parameter and by the body, and not exported. Cases in `grammar_test` and
`parse_test` cover the syntax. Upstream Agda 2.8.0 agrees on seven sources.
110 of the 1,187 modules of the fixture check.
