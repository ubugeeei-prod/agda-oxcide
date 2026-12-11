-- feature: copatterns/scope
-- expect: reject
-- agda-error: [AmbiguousOverloadedProjection]
module ch24_copatterns.ex19_reject_section_copy_of_projection where

-- The copy that opening `Cat C` makes of `Equiv.sym` takes the section's
-- `C : Cat` first, so it applies to `C` as well as the record module's own
-- definition does: several candidates match.

record Rel (A : Set) : Set where
  field sym : A → A

record Cat : Set₁ where
  field
    Obj : Set
    rel : Rel Obj
  module Equiv = Rel rel

module _ (C : Cat) where
  open Cat C
  open Cat using (module Equiv)

  flip : Cat.Obj C → Cat.Obj C
  flip x = Equiv.sym C x
