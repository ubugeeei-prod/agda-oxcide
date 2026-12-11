-- feature: copatterns/scope
-- expect: accept
module ch24_copatterns.ex18_qualified_overloaded_projection where

-- A qualified name looks in every module of its first name. `Equiv` is
-- the module of the record `Cat`, whose definitions take a `Cat`, and the
-- module of the opened `C`. The latter takes the parameters of the section
-- first, so only the former applies to `C`.

record Rel (A : Set) : Set where
  field sym : A → A

record Cat : Set₁ where
  field
    Obj : Set
    rel : Rel Obj
  module Equiv = Rel rel

module _ {X : Set} (C : Cat) where
  open Cat C
  open Cat using (module Equiv)

  flip : Cat.Obj C → Cat.Obj C
  flip x = Equiv.sym C x
