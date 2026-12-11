-- feature: prop/option
-- expect: reject
-- agda-error: Not in scope:
-- `Prop` is only in scope with the --prop option; without it, Agda only
-- suggests the qualified `Agda.Primitive.Prop`.
module ch31_prop.ex18_needs_flag where

data ⊥ : Prop where
